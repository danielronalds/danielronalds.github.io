defmodule Mix.Tasks.Blog.Build do
  use Mix.Task

  alias Blog.Generation
  alias Blog.Parsing.{Markdown, Routes}

  @shortdoc "Builds the static site"
  @requirements ["app.start"]

  @moduledoc """
  Builds the static site from Markdown.

      mix blog.build
      mix blog.build <source> <destination>

  Defaults to `../site/` and `../dist/`. The build clears the destination directory.
  """

  @impl Mix.Task
  def run([]), do: run(["../site/", "../dist/"])

  def run([source, destination]) do
    with {:ok, routes, navigation} <- Routes.parse(source, destination),
         :ok <- Generation.generate(source, destination, routes, navigation, &Markdown.parse/1) do
      Enum.each(routes, &Mix.shell().info("#{&1.source} -> #{&1.destination}"))
    else
      {:error, error} -> Mix.raise(Exception.message(error))
    end
  end

  def run(_arguments), do: Mix.raise("usage: mix blog.build [<source> <destination>]")
end
