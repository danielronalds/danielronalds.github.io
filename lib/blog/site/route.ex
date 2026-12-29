defmodule Blog.Site.Route do
  @moduledoc false

  @enforce_keys [:source, :destination]
  defstruct [:source, :destination]

  @type t :: %__MODULE__{source: Path.t(), destination: Path.t()}
end
