# Project guide

This personal site uses an Elixir Mix project to turn Markdown from `site/` into HTML in `dist/`.

## Development

Use Elixir 1.20.5 and Erlang/OTP 27 with `mix` on your PATH. If Distrobox is installed, enter the `elixir` container with `distrobox enter elixir` before running the development tasks.

- `mise run setup` installs Hex, Rebar and the generator's locked dependencies.
- `mise run dev` runs `mix blog.build` from `site-generator/` to build the site.
- `mise run test` runs `mix test --warnings-as-errors`. CI also checks Elixir formatting.
- `mise run serve` builds and serves the site with browser live reload at `http://127.0.0.1:8000`. Air proxies requests to the Elixir server on port `8011`.
- The generator removes its destination directory before writing HTML. Use `dist/` or a dedicated temporary directory as the destination. `dist/` is generated and ignored by Git.

### Previews in separate worktrees

Each worktree has its own `dist/` and `.air/` directories. Ports are shared across worktrees on the same machine. When another preview is running, choose two free ports for your worktree. The following command uses ports 8020 and 8021.

```sh
BLOG_PROXY_PORT=8020 BLOG_APP_PORT=8021 mise run serve
```

Open the proxy URL, `http://127.0.0.1:8020/` in this example, to get browser live reload. The overrides apply only to that invocation.

## Source layout

- `site/index.md` is the homepage. A nested `index.md` becomes its directory's `index.html`. Other pages get their own directory, so `site/posts/hello.md` becomes `dist/posts/hello/index.html`.
- `site-generator/` contains the Mix project. Its build and preview tasks live in `site-generator/lib/mix/tasks/blog/`.
- `site-generator/lib/blog/parsing/` discovers routes and renders GitHub Flavoured Markdown. Route discovery skips hidden paths, symlinks and files without the lowercase `.md` extension, and rejects duplicate destinations. Markdown rendering allows raw HTML from repository-authored content. ExUnit tests live in `site-generator/test/blog/parsing/`.
- `site-generator/lib/blog/generation.ex` writes pages using the shared EEx view in `site/templates/`. It copies `site/assets/` to `dist/assets/`, so templates and Markdown can use URLs such as `/assets/style.css`.

## Deployment

`.github/workflows/deploy-pages.yml` tests and builds on pull requests, pushes to `main` and manual runs. On pushes to `main` and manual runs, it publishes `dist/` to GitHub Pages with the root `CNAME` file.
