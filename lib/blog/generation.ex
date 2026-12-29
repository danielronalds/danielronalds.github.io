defmodule Blog.Generation do
  @moduledoc false

  alias Blog.Generation.Assets
  alias Blog.Site.{NavigationLink, Route}
  alias Blog.View

  @type markdown_parser :: (Path.t() -> {:ok, String.t()} | {:error, Exception.t()})

  @spec generate(Path.t(), Path.t(), [Route.t()], [NavigationLink.t()], markdown_parser()) ::
          :ok | {:error, Exception.t()}
  def generate(source, destination, routes, navigation, parse_markdown) do
    source_parts = source |> Path.expand() |> Path.split()
    destination_parts = destination |> Path.expand() |> Path.split()

    if List.starts_with?(source_parts, destination_parts) do
      raise ArgumentError, "destination #{inspect(destination)} contains the source directory"
    end

    view = View.load!(source)
    File.rm_rf!(destination)

    if routes != [] do
      Assets.copy!(source, destination)
    end

    Enum.reduce_while(routes, :ok, fn %Route{source: path, destination: output}, :ok ->
      case parse_markdown.(path) do
        {:ok, content} ->
          page = View.render(view, content, navigation)
          File.mkdir_p!(Path.dirname(output))
          File.write!(output, page)
          {:cont, :ok}

        {:error, error} ->
          {:halt, {:error, error}}
      end
    end)
  rescue
    error in [
      File.Error,
      ArgumentError,
      EEx.SyntaxError,
      SyntaxError,
      TokenMissingError,
      CompileError
    ] ->
      {:error, error}
  end
end
