defmodule Mix.Tasks.Blog.Serve do
  use Mix.Task

  alias Blog.Preview

  @shortdoc "Serves the generated site"
  @requirements ["app.start"]

  @moduledoc """
  Serves the generated pages and assets.

      mix blog.serve
      mix blog.serve --addr 127.0.0.1:8011 ../dist/

  Defaults to `../dist/` and `127.0.0.1:8000`.
  """

  @impl Mix.Task
  def run(arguments) do
    {options, paths} = OptionParser.parse!(arguments, strict: [addr: :string])

    directory =
      case paths do
        [] -> "../dist/"
        [directory] -> directory
        _extra -> Mix.raise("usage: mix blog.serve [--addr address] [<directory>]")
      end

    unless File.dir?(directory) do
      Mix.raise("#{inspect(directory)} is not a directory")
    end

    address = Keyword.get(options, :addr, "127.0.0.1:8000")

    with {:ok, %URI{host: host, port: port, path: nil, userinfo: nil, query: nil, fragment: nil}}
         when port in 0..65_535 <- URI.new("//" <> address),
         {:ok, ip} <- resolve_host(host),
         {:ok, server} <-
           Bandit.start_link(plug: {Preview, directory}, ip: ip, port: port, startup_log: false) do
      Mix.shell().info("Serving #{directory} at http://#{address}/")
      monitor = Process.monitor(server)

      receive do
        {:DOWN, ^monitor, :process, ^server, :normal} ->
          :ok

        {:DOWN, ^monitor, :process, ^server, reason} ->
          Mix.raise("preview stopped: #{inspect(reason)}")
      end
    else
      {:ok, %URI{}} -> Mix.raise("invalid listen address #{inspect(address)}")
      {:error, reason} -> Mix.raise("listen on #{inspect(address)}: #{inspect(reason)}")
    end
  end

  defp resolve_host(host) when host in [nil, ""], do: {:ok, {0, 0, 0, 0}}

  defp resolve_host(host) do
    host = String.to_charlist(host)

    case :inet.parse_address(host) do
      {:ok, ip} -> {:ok, ip}
      {:error, :einval} -> :inet.getaddr(host, :inet)
    end
  end
end
