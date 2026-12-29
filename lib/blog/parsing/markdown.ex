defmodule Blog.Parsing.Markdown do
  @moduledoc false

  @front_matter ~r/\A---[ \t]*\r?\n(.*?)^---[ \t]*\r?(?:\n|\z)/ms

  @spec parse(Path.t()) :: {:ok, String.t()} | {:error, Exception.t()}
  def parse(path) do
    {markdown, _metadata} = read!(path)

    case MDExNative.to_html(markdown,
           extension: [strikethrough: true, autolink: true, tasklist: true, table: true],
           render: [unsafe: true]
         ) do
      {:ok, ""} ->
        {:ok, ""}

      {:ok, html} ->
        {:ok, html <> "\n"}

      {:error, error} ->
        {:error,
         %ArgumentError{
           message: "render markdown file #{inspect(path)}: #{Exception.message(error)}"
         }}
    end
  rescue
    error in [File.Error, ArgumentError] -> {:error, error}
  end

  @spec read!(Path.t()) :: {String.t(), map()}
  def read!(path) do
    markdown =
      case File.read(path) do
        {:ok, markdown} ->
          markdown

        {:error, reason} ->
          raise File.Error, action: "read markdown file", path: path, reason: reason
      end

    case Regex.run(@front_matter, markdown) do
      [header, yaml] ->
        metadata =
          case YamlElixir.read_from_string(yaml) do
            {:ok, nil} ->
              %{}

            {:ok, metadata} when is_map(metadata) ->
              metadata

            {:ok, _other} ->
              raise ArgumentError, "front matter in #{inspect(path)} must be a map"

            {:error, error} ->
              raise ArgumentError,
                    "parse front matter in #{inspect(path)}: #{Exception.message(error)}"
          end

        {binary_slice(markdown, byte_size(header)..-1//1), metadata}

      nil ->
        {markdown, %{}}
    end
  end
end
