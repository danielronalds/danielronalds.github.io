# Project guide

This personal site uses an Elixir Mix project to turn Markdown from `web/` into HTML in `dist/`.

## Development

Run Elixir 1.20.5 and Erlang/OTP 27 in the `elixir` Distrobox. Install Hex, Rebar and the project's locked dependencies using the commands in the README.

- `mise run dev` runs `mix blog web/ dist/` in the Distrobox to build the site.
- `mise run test` runs `mix test --warnings-as-errors` in the Distrobox. CI also checks Elixir formatting.
- `mise run serve` builds and serves the site with browser live reload at `http://127.0.0.1:8000`. Air proxies requests to the Elixir server on port `8011`.
- The generator removes its destination directory before writing HTML. Use `dist/` or a dedicated temporary directory as the destination. `dist/` is generated and ignored by Git.

### Previews in separate worktrees

Each worktree has its own `dist/` and `.air/` directories. Ports are shared across worktrees on the same machine. When another preview is running, choose two free ports for your worktree. The following command uses ports 8020 and 8021.

```sh
BLOG_PROXY_PORT=8020 BLOG_APP_PORT=8021 mise run serve
```

Open the proxy URL, `http://127.0.0.1:8020/` in this example, to get browser live reload. The overrides apply only to that invocation.

## Source layout

- `web/index.md` is the homepage. A nested `index.md` becomes its directory's `index.html`. Other pages get their own directory, so `web/posts/hello.md` becomes `dist/posts/hello/index.html`.
- `lib/mix/tasks/blog.ex` is the Mix entry point. `Blog.CLI` handles the build and serve commands.
- `lib/blog/parsing/` discovers routes and renders GitHub Flavoured Markdown. Route discovery skips hidden paths, symlinks and files without the lowercase `.md` extension, and rejects duplicate destinations. Markdown rendering allows raw HTML from repository-authored content. ExUnit tests live in `test/blog/parsing/`.
- `lib/blog/generation.ex` writes pages using the shared EEx view in `web/templates/`. It copies `web/assets/` to `dist/assets/`, so templates and Markdown can use URLs such as `/assets/style.css`.

## Deployment

`.github/workflows/deploy-pages.yml` tests and builds on pull requests, pushes to `main` and manual runs. On pushes to `main` and manual runs, it publishes `dist/` to GitHub Pages with the root `CNAME` file.
