defmodule Blog.MixProject do
  use Mix.Project

  def project do
    [
      app: :blog,
      version: "0.1.0",
      elixir: "~> 1.20.5",
      deps: [
        {:bandit, "~> 1.16"},
        {:plug, "~> 1.20"},
        {:mdex_native, "~> 0.5.1"},
        {:yaml_elixir, "~> 2.14"}
      ]
    ]
  end

  def application do
    [extra_applications: [:eex, :logger]]
  end
end
