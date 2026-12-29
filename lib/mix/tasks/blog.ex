defmodule Mix.Tasks.Blog do
  use Mix.Task

  @shortdoc "Builds or serves the static site"

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")

    case Blog.CLI.run(args) do
      :ok ->
        :ok

      {:error, status, message} ->
        Mix.shell().error(message)
        System.halt(status)
    end
  end
end
