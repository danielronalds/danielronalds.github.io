# My Site

This is my personal site. Site content, assets and templates live in `site/`. The Elixir Mix project lives in `site-generator/`.

## Development

Use the `elixir` Distrobox with Elixir 1.20.5 and Erlang/OTP 27. Run these Mise tasks from the repository root.

- `mise run setup` installs Hex, Rebar and the Mix project's locked dependencies.
- `mise run dev` builds `site/` into `dist/`.
- `mise run test` runs ExUnit with compiler warnings treated as errors.
- `mise run serve` previews the site with live reload at <http://127.0.0.1:8000/>.

For direct Mix commands, enter the Distrobox and run `mix blog.build` or `mix blog.serve` from `site-generator/`. Both tasks use the repository's `dist/` directory by default. The build clears its destination before writing. The EEx template and Markdown are intended for trusted repository content.
