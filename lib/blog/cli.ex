defmodule Blog.CLI do
  @moduledoc false

  alias Blog.{Generation, Preview}
  alias Blog.Parsing.{Markdown, Routes}

  @usage "usage: mix blog <source> <destination> | mix blog serve [--addr address] <directory>"
  @serve_usage "usage: mix blog serve [--addr address] <directory>"

  @spec run([String.t()]) :: :ok | {:error, non_neg_integer(), String.t()}
  def run(["serve" | args]), do: serve(args)

  def run([source, destination]) do
    case Routes.parse(source, destination) do
      {:ok, routes, navigation} ->
        case Generation.generate(source, destination, routes, navigation, &Markdown.parse/1) do
          :ok ->
            Enum.each(routes, &IO.puts("#{&1.source} -> #{&1.destination}"))
            :ok

          {:error, error} ->
            {:error, 3, Exception.message(error)}
        end

      {:error, error} ->
        {:error, 2, Exception.message(error)}
    end
  end

  def run(_args), do: {:error, 1, @usage}

  defp serve(args) do
    args =
      Enum.map(args, fn
        "-addr" -> "--addr"
        "-addr=" <> address -> "--addr=" <> address
        other -> other
      end)

    case OptionParser.parse(args, strict: [addr: :string, help: :boolean], aliases: [h: :help]) do
      {options, paths, []} ->
        case {Keyword.get(options, :help), paths} do
          {true, _paths} ->
            IO.puts(@serve_usage)

          {_help, [directory]} ->
            start_server(directory, Keyword.get(options, :addr, "127.0.0.1:8000"))

          _usage_error ->
            {:error, 1, @serve_usage}
        end

      _usage_error ->
        {:error, 1, @serve_usage}
    end
  end

  defp start_server(directory, address) do
    with %File.Stat{type: :directory} <- File.stat!(directory),
         {:ok, %URI{host: host, port: port, path: nil, userinfo: nil, query: nil, fragment: nil}}
         when port in 0..65_535 <- URI.new("//" <> address),
         {:ok, ip} <- resolve_host(host),
         {:ok, pid} <-
           Bandit.start_link(plug: {Preview, directory}, ip: ip, port: port, startup_log: false) do
      IO.puts("Serving #{directory} at http://#{address}/")
      monitor = Process.monitor(pid)

      receive do
        {:DOWN, ^monitor, :process, ^pid, :normal} -> :ok
        {:DOWN, ^monitor, :process, ^pid, reason} -> {:error, 4, inspect(reason)}
      end
    else
      %File.Stat{} -> {:error, 4, "#{inspect(directory)} is not a directory"}
      {:ok, %URI{}} -> {:error, 4, "invalid listen address #{inspect(address)}"}
      {:error, reason} -> {:error, 4, "listen on #{inspect(address)}: #{inspect(reason)}"}
    end
  rescue
    error in File.Error -> {:error, 4, Exception.message(error)}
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
