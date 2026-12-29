defmodule Blog.Parsing.RoutesTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureLog

  alias Blog.Parsing.Routes
  alias Blog.Site.{NavigationLink, Route}

  @moduletag :tmp_dir

  setup %{tmp_dir: directory} do
    source = Path.join(directory, "web")
    destination = Path.join(directory, "dist")
    %{source: source, destination: destination}
  end

  test "produces routes and weighted navigation for the example tree", context do
    write_page(context, "recommended-readings.md")
    write_page(context, "posts/index.md", "---\nnav_weight: 0\n---\n")
    write_page(context, "projects.md", "---\nnav_weight: 0\n---\n")
    write_page(context, "index.md")
    write_page(context, "posts/building-wade.md", "---\nnav_weight: -10\n---\n")

    assert {:ok, routes, navigation} = Routes.parse(context.source, context.destination)

    assert routes == [
             route(context, "index.md", "index.html"),
             route(context, "posts/building-wade.md", "posts/building-wade/index.html"),
             route(context, "posts/index.md", "posts/index.html"),
             route(context, "projects.md", "projects/index.html"),
             route(context, "recommended-readings.md", "recommended-readings/index.html")
           ]

    assert navigation == [
             %NavigationLink{label: "Posts", url: "/posts/"},
             %NavigationLink{label: "Projects", url: "/projects/"},
             %NavigationLink{label: "Home", url: "/"},
             %NavigationLink{label: "Recommended Readings", url: "/recommended-readings/"}
           ]

    refute File.exists?(context.destination)
  end

  test "maps nested Markdown pages", context do
    write_page(context, "posts/2026/hello.md")

    assert {:ok, routes, []} = Routes.parse(context.source, context.destination)
    assert routes == [route(context, "posts/2026/hello.md", "posts/2026/hello/index.html")]
  end

  test "only treats the exact index filename as an index page", context do
    write_page(context, "index.md")
    write_page(context, "Index.md")
    write_page(context, "posts/index.md")

    assert {:ok, routes, _navigation} = Routes.parse(context.source, context.destination)

    assert routes == [
             route(context, "Index.md", "Index/index.html"),
             route(context, "index.md", "index.html"),
             route(context, "posts/index.md", "posts/index.html")
           ]
  end

  test "skips unsupported files and logs each one at debug level", context do
    unsupported = ["document.html", "image.png", "LICENSE", "page.MD"]
    Enum.each(unsupported, &write_page(context, &1))
    write_page(context, "page.md")

    assert {{:ok, routes, _navigation}, logs} =
             with_log([level: :debug], fn -> Routes.parse(context.source, context.destination) end)

    assert routes == [route(context, "page.md", "page/index.html")]
    assert length(Regex.scan(~r/\[debug\]/, logs)) == length(unsupported)

    for path <- unsupported do
      assert logs =~ Path.join(context.source, path)
    end

    assert logs =~ ~s(reason="unsupported file type")
  end

  test "skips hidden files and logs them at debug level", context do
    hidden_path = write_page(context, ".draft.md")
    write_page(context, "published.md")

    assert {{:ok, routes, _navigation}, logs} =
             with_log([level: :debug], fn -> Routes.parse(context.source, context.destination) end)

    assert routes == [route(context, "published.md", "published/index.html")]
    assert logs =~ "[debug]"
    assert logs =~ hidden_path
    assert logs =~ ~s(reason="hidden path")
  end

  test "skips hidden directories without traversing them", context do
    write_page(context, ".drafts/index.md")
    write_page(context, ".drafts/nested.md")

    assert {{:ok, [], []}, logs} =
             with_log([level: :debug], fn -> Routes.parse(context.source, context.destination) end)

    assert length(Regex.scan(~r/\[debug\]/, logs)) == 1
    assert logs =~ Path.join(context.source, ".drafts")
    refute logs =~ "index.md"
    refute logs =~ "nested.md"
  end

  test "skips symbolic links and logs each one at warning level", context do
    target_directory = Path.join(context.tmp_dir, "targets")
    File.mkdir_p!(target_directory)
    target_file = Path.join(target_directory, "index.md")
    File.write!(target_file, "content")
    File.mkdir_p!(context.source)
    linked_file = Path.join(context.source, "linked.md")
    linked_directory = Path.join(context.source, "linked-posts")
    File.ln_s!(target_file, linked_file)
    File.ln_s!(target_directory, linked_directory)

    assert {{:ok, [], []}, logs} =
             with_log([level: :warning], fn ->
               Routes.parse(context.source, context.destination)
             end)

    assert length(Regex.scan(~r/\[warning\]/, logs)) == 2
    assert logs =~ linked_file
    assert logs =~ linked_directory
    assert logs =~ ~s(reason="symbolic links are not supported")
  end

  test "rejects destination collisions and identifies both sources", context do
    page = write_page(context, "posts.md")
    index = write_page(context, "posts/index.md")

    assert {:error, %ArgumentError{message: message}} =
             Routes.parse(context.source, context.destination)

    assert message =~ page
    assert message =~ index
    assert message =~ Path.join(context.destination, "posts/index.html")
  end

  test "rejects a missing source directory", context do
    assert {:error, %File.Error{reason: :enoent, path: path}} =
             Routes.parse(context.source, context.destination)

    assert path == context.source
  end

  test "rejects a source that is a regular file", context do
    source = Path.join(context.tmp_dir, "web.md")
    File.write!(source, "content")

    assert {:error, %ArgumentError{message: message}} = Routes.parse(source, context.destination)
    assert message =~ "is not a directory"
  end

  test "rejects a source that is a symbolic link", context do
    File.ln_s!(context.tmp_dir, context.source)

    assert {:error, %ArgumentError{message: message}} =
             Routes.parse(context.source, context.destination)

    assert message =~ "is not a directory"
  end

  test "returns routes in source path order", context do
    zebra = write_page(context, "zebra.md")
    middle = write_page(context, "middle/page.md")
    alpha = write_page(context, "alpha.md")

    assert {:ok, routes, _navigation} = Routes.parse(context.source, context.destination)
    assert Enum.map(routes, & &1.source) == [alpha, middle, zebra]
  end

  defp write_page(context, relative_path, content \\ "content") do
    path = Path.join(context.source, relative_path)
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, content)
    path
  end

  defp route(context, source, destination) do
    %Route{
      source: Path.join(context.source, source),
      destination: Path.join(context.destination, destination)
    }
  end
end
