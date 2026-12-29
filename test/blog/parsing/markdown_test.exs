defmodule Blog.Parsing.MarkdownTest do
  use ExUnit.Case, async: true

  alias Blog.Parsing.Markdown

  @tag :tmp_dir
  test "renders a Markdown document", %{tmp_dir: directory} do
    path = Path.join(directory, "document.md")

    File.write!(path, """
    # Hello

    A paragraph with a [link](https://example.com).

    - First
    - Second
    """)

    assert {:ok, html} = Markdown.parse(path)
    assert html =~ "<h1>Hello</h1>"
    assert html =~ ~s(<p>A paragraph with a <a href="https://example.com">link</a>.</p>)
    assert html =~ "<ul>"
    assert html =~ "<li>First</li>"
    assert html =~ "<li>Second</li>"
  end

  @tag :tmp_dir
  test "omits front matter with CRLF line endings", %{tmp_dir: directory} do
    path = Path.join(directory, "writing.md")
    File.write!(path, "---\r\nnav_weight: 20\r\n---\r\n\r\n# Writing\r\n")

    assert Markdown.parse(path) == {:ok, "<h1>Writing</h1>\n"}
  end

  @tag :tmp_dir
  test "renders GitHub Flavoured Markdown", %{tmp_dir: directory} do
    path = Path.join(directory, "document.md")

    File.write!(path, """
    ~~Removed~~

    https://example.com

    - [x] Complete

    | Name | Value |
    | --- | --- |
    | First | Second |
    """)

    assert {:ok, html} = Markdown.parse(path)
    assert html =~ "<del>Removed</del>"
    assert html =~ ~s(<a href="https://example.com">https://example.com</a>)
    assert html =~ ~s(type="checkbox")
    assert html =~ "<table>"
  end

  @tag :tmp_dir
  test "allows raw HTML", %{tmp_dir: directory} do
    path = Path.join(directory, "document.md")
    raw_html = ~s(<section data-kind="trusted">Trusted content</section>)
    File.write!(path, raw_html)

    assert {:ok, html} = Markdown.parse(path)
    assert html =~ raw_html
  end

  @tag :tmp_dir
  test "returns empty content for an empty document", %{tmp_dir: directory} do
    path = Path.join(directory, "empty.md")
    File.write!(path, "")

    assert Markdown.parse(path) == {:ok, ""}
  end

  @tag :tmp_dir
  test "reports the reason and path of a missing Markdown file", %{tmp_dir: directory} do
    path = Path.join(directory, "missing.md")

    assert {:error, %File.Error{reason: :enoent, path: ^path, action: "read markdown file"}} =
             Markdown.parse(path)
  end

  @tag :tmp_dir
  test "reports a file reading error for a directory", %{tmp_dir: directory} do
    assert {:error, %File.Error{path: ^directory, action: "read markdown file"}} =
             Markdown.parse(directory)
  end
end
