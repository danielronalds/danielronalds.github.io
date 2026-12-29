defmodule Blog.Generation.Assets do
  @moduledoc false

  @spec copy!(Path.t(), Path.t()) :: :ok
  def copy!(source, destination) do
    assets = Path.join(source, "assets")

    case File.lstat(assets) do
      {:ok, %File.Stat{type: :directory}} ->
        copy_directory!(assets, Path.join(destination, "assets"))

      {:ok, _other} ->
        :ok

      {:error, :enoent} ->
        :ok

      {:error, reason} ->
        raise File.Error, action: "read site assets", path: assets, reason: reason
    end
  end

  defp copy_directory!(source, destination) do
    for name <- File.ls!(source), not String.starts_with?(name, ".") do
      input = Path.join(source, name)
      output = Path.join(destination, name)

      case File.lstat!(input).type do
        :directory ->
          copy_directory!(input, output)

        :regular ->
          File.mkdir_p!(destination)
          File.cp!(input, output)

        _other ->
          :ok
      end
    end

    :ok
  end
end
