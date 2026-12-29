# My Site

This is my personal site.

## Development

Use the `elixir` Distrobox with Elixir 1.20.5 and Erlang/OTP 27. From the repository root, install the project dependencies.

```sh
distrobox enter elixir -- mix local.hex --if-missing --force
distrobox enter elixir -- mix local.rebar --if-missing --force
distrobox enter elixir -- mix deps.get --check-locked
```

- `mise run dev` builds `web/` into `dist/`.
- `mise run test` runs ExUnit with compiler warnings treated as errors.
- `mise run serve` previews the site with live reload at <http://127.0.0.1:8000/>.

Inside the Distrobox, use `mix blog web/ dist/` to build the site and `mix blog serve dist/` to serve the generated pages and assets. The build clears the destination before writing. The EEx template and Markdown are intended for trusted repository content.
