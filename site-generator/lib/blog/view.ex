defmodule Blog.View do
  @moduledoc false

  def load!(source) do
    template = EEx.compile_file(Path.join(source, "templates/root.html.eex"))

    {renderer, _bindings} =
      Code.eval_quoted(
        quote do
          fn var!(assigns) -> unquote(template) end
        end
      )

    renderer
  end

  def render(view, content, navigation) do
    view.(content: content, navigation: navigation)
  end
end
