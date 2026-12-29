defmodule Blog.Parsing.Routes do
  @moduledoc false

  alias Blog.Parsing.Markdown
  alias Blog.Site.{NavigationLink, Route}
  require Logger

  @spec parse(Path.t(), Path.t()) ::
          {:ok, [Route.t()], [NavigationLink.t()]} | {:error, Exception.t()}
  def parse(source, destination) do
    case File.lstat!(source) do
      %File.Stat{type: :directory} -> :ok
      _other -> raise ArgumentError, "source path #{inspect(source)} is not a directory"
    end

    routes =
      source
      |> walk([], destination, %{})
      |> Map.values()
      |> Enum.sort_by(& &1.source)

    navigation =
      routes
      |> Enum.flat_map(fn %Route{source: path, destination: output} ->
        case output |> Path.relative_to(destination) |> Path.split() do
          ["index.html"] -> [weighted_link(path, %NavigationLink{label: "Home", url: "/"})]
          [folder, "index.html"] -> [weighted_link(path, folder_link(folder))]
          _nested -> []
        end
      end)
      |> Enum.sort_by(fn {weight, _link} -> weight end)
      |> Enum.map(fn {_weight, link} -> link end)

    {:ok, routes, navigation}
  rescue
    error in [File.Error, ArgumentError] -> {:error, error}
  end

  defp walk(source, relative_parts, destination, routes) do
    Path.join([source | relative_parts])
    |> File.ls!()
    |> Enum.sort()
    |> Enum.reduce(routes, fn name, routes ->
      parts = relative_parts ++ [name]
      path = Path.join([source | parts])

      case File.lstat!(path).type do
        :symlink ->
          Logger.warning(
            "skipping symbolic link path=#{path} reason=\"symbolic links are not supported\""
          )

          routes

        _type when binary_part(name, 0, 1) == "." ->
          Logger.debug("skipping hidden path path=#{path} reason=\"hidden path\"")
          routes

        :directory when parts == ["assets"] ->
          routes

        :directory ->
          walk(source, parts, destination, routes)

        :regular ->
          if Path.extname(name) == ".md" do
            directories = Enum.drop(parts, -1)
            page = if name == "index.md", do: [], else: [Path.rootname(name)]
            output = Path.join([destination | directories ++ page ++ ["index.html"]])

            case routes do
              %{^output => %Route{source: existing}} ->
                raise ArgumentError,
                      "route destination collision: #{inspect(existing)} and #{inspect(path)} both map to #{inspect(output)}"

              _new_route ->
                Map.put(routes, output, %Route{source: path, destination: output})
            end
          else
            Logger.debug("skipping file path=#{path} reason=\"unsupported file type\"")
            routes
          end

        _other ->
          routes
      end
    end)
  end

  defp folder_link(folder) do
    label =
      folder
      |> String.replace("-", " ")
      |> String.split()
      |> Enum.map_join(" ", fn word ->
        {initial, rest} = String.next_codepoint(word)
        String.capitalize(initial) <> rest
      end)

    segment = URI.encode(folder, fn byte -> URI.char_unreserved?(byte) or byte in ~c":@&=+$" end)
    %NavigationLink{label: if(label == "", do: folder, else: label), url: "/#{segment}/"}
  end

  defp weighted_link(path, link) do
    {_markdown, metadata} = Markdown.read!(path)

    case metadata do
      %{"nav_weight" => weight} when is_integer(weight) ->
        {{0, weight}, link}

      %{"nav_weight" => _other} ->
        raise ArgumentError, "nav_weight in #{inspect(path)} must be an integer"

      _unweighted ->
        {{1, 0}, link}
    end
  end
end
