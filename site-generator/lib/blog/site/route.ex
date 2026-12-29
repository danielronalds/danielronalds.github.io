defmodule Blog.Site.Route do
  @moduledoc false

  @enforce_keys [:source, :destination]
  defstruct [:source, :destination]
end
