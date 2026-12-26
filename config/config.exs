# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :manga_watcher, :page_downloader, MangaWatcher.Manga.Downloader
config :manga_watcher, :browser_downloader, MangaWatcher.Manga.BrowserDownloader

config :manga_watcher, :same_host_interval, 500

config :manga_watcher,
  ecto_repos: [MangaWatcher.Repo]

# Configures the endpoint
config :manga_watcher, MangaWatcherWeb.Endpoint,
  adapter: Bandit.PhoenixAdapter,
  url: [host: "localhost"],
  render_errors: [
    formats: [html: MangaWatcherWeb.ErrorHTML, json: MangaWatcherWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: MangaWatcher.PubSub,
  live_view: [signing_salt: "1son+TQs"]

config :manga_watcher, :basic_auth, enabled: false

config :manga_watcher, MangaWatcher.Manga.UpdatePoller, enabled: false

# Configures the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :manga_watcher, MangaWatcher.Mailer, adapter: Swoosh.Adapters.Local

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.23.0",
  default: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "3.3.2",
  default: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id, :job_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

config :ex_aws, http_client: ExAws.Request.Req
config :swoosh, :api_client, Swoosh.ApiClient.Req

config :waffle,
  http_client: Waffle.HTTPClient.Req,
  storage: Waffle.Storage.Local,
  bucket: "local-bucket",
  storage_dir: "images",
  storage_dir_prefix: "priv/static"

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
