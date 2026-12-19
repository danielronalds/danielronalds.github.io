# Project guide

This personal site uses a Go static site generator to turn Markdown from `web/` into HTML in `dist/`. The project uses Go 1.26.3, as declared in `go.mod` and `mise.toml`.

## Development

- `mise run dev` or `go run ./cmd/blog/ web/ dist/` builds the site.
- `mise run test` runs the Go tests through gotestsum. `go test ./...` runs the same suite directly and is the command used in CI.
- `mise run serve` builds and serves the site with browser live reload at `http://127.0.0.1:8000`. Air proxies requests to the Go server on port `8011`.
- The generator removes its destination directory before writing HTML. Use `dist/` or a dedicated temporary directory as the destination. `dist/` is generated and gitignored.

### Previews in separate worktrees

Each worktree has its own `dist/` and `.air/` directories. Ports are shared across worktrees on the same machine. When another preview is running, choose two free ports for your worktree. The following command uses ports 8020 and 8021.

```sh
BLOG_PROXY_PORT=8020 BLOG_APP_PORT=8021 mise run serve
```

Open the proxy URL, `http://127.0.0.1:8020/` in this example, to get browser live reload. The overrides apply only to that invocation.

## Source layout

- `web/index.md` is the homepage. A nested `index.md` becomes its directory's `index.html`. Other pages get their own directory, so `web/posts/hello.md` becomes `dist/posts/hello/index.html`.
- `cmd/blog/` is the CLI entry point. It accepts a source directory and a destination directory.
- `internal/parsing/` discovers routes and renders GitHub Flavored Markdown with Goldmark. Route discovery skips hidden paths, symlinks, and files without the lowercase `.md` extension, and rejects duplicate destinations. Markdown rendering allows raw HTML from repository-authored content. Tests for both behaviors live alongside the parser code.
- `internal/generation/` writes pages using the shared HTML template in `web/templates/`. It copies `web/assets/` to `dist/assets/`, so templates and Markdown can use URLs such as `/assets/style.css`.

## Deployment

`.github/workflows/deploy-pages.yml` runs on pushes to `main` and can be triggered manually. It tests and builds the site, copies the root `CNAME` into `dist/` after generation, and publishes `dist/` to GitHub Pages.
