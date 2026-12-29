defmodule Blog.Preview do
  @moduledoc false

  @behaviour Plug

  import Plug.Conn

  @impl Plug
  def init(directory) do
    static = Plug.Static.init(at: "/", from: directory)
    {directory, static}
  end

  @impl Plug
  def call(conn, {directory, static}) do
    conn = register_before_send(conn, &put_resp_header(&1, "cache-control", "no-store"))

    with method when method in ["GET", "HEAD"] <- conn.method,
         false <- String.ends_with?(conn.request_path, "/index.html"),
         %{halted: false} = conn <- Plug.Static.call(conn, static) do
      serve_index(conn, directory, static)
    else
      true -> redirect(conn, "./")
      %{halted: true} = conn -> conn
      _method -> send_resp(conn, 404, "Not found")
    end
  end

  defp serve_index(conn, directory, static) do
    if String.ends_with?(conn.request_path, "/") do
      case Plug.Static.call(%{conn | path_info: conn.path_info ++ ["index.html"]}, static) do
        %{halted: true} = conn -> conn
        conn -> send_resp(conn, 404, "Not found")
      end
    else
      segments = Enum.map(conn.path_info, &URI.decode/1)

      if File.regular?(Path.join([directory | segments ++ ["index.html"]])) do
        redirect(conn, "./" <> List.last(conn.path_info) <> "/")
      else
        send_resp(conn, 404, "Not found")
      end
    end
  end

  defp redirect(conn, path) do
    suffix = if conn.query_string == "", do: "", else: "?" <> conn.query_string
    conn |> put_resp_header("location", path <> suffix) |> send_resp(301, "")
  end
end
