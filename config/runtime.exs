import Config

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/manga_watcher start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.

# optional, only needed for websites with the "use browser" setting
if browser_url = config_env() != :test && System.get_env("BROWSER_URL") do
  config :manga_watcher, MangaWatcher.Manga.BrowserDownloader,
    url: browser_url,
    token: System.fetch_env!("BROWSER_TOKEN")
end

if config_env() == :prod do
  config :manga_watcher, MangaWatcher.Repo,
    username: System.fetch_env!("DB_USERNAME"),
    password: System.fetch_env!("DB_PASSWORD"),
    hostname: System.fetch_env!("DB_HOSTNAME"),
    database: System.fetch_env!("DB_NAME"),
    pool_size: String.to_integer(System.get_env("POOL_SIZE", "5"))

  config :manga_watcher, MangaWatcherWeb.Endpoint,
    url: [
      host: System.fetch_env!("PHX_HOST"),
      port: 80
    ],
    http: [
      ip: {0, 0, 0, 0},
      port: String.to_integer(System.get_env("PHX_PORT", "3000"))
    ],
    server: true,
    secret_key_base: System.fetch_env!("SECRET_KEY_BASE")

  config :waffle,
    storage: Waffle.Storage.S3,
    bucket: "default-bucket"

  config :ex_aws,
    access_key_id: System.fetch_env!("S3_ACCESS_KEY_ID"),
    secret_access_key: System.fetch_env!("S3_SECRET_ACCESS_KEY")

  config :ex_aws, :s3, MangaWatcher.S3Config.endpoint_options(System.fetch_env!("S3_ENDPOINT"))
end
