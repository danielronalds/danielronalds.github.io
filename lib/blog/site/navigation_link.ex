defmodule Blog.Site.NavigationLink do
  @moduledoc false

  @enforce_keys [:label, :url]
  defstruct [:label, :url]

  @type t :: %__MODULE__{label: String.t(), url: String.t()}
end
