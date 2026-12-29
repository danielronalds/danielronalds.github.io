defmodule Blog.Site.NavigationLink do
  @moduledoc false

  @enforce_keys [:label, :url]
  defstruct [:label, :url]
end
