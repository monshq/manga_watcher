defmodule MangaWatcher.Manga.BrowserDownloader do
  @moduledoc """
  Downloads pages through the http api of a Blood Browser service, for websites
  that reject the app's own requests. Scripts are not executed, so it does not
  help with pages rendered by javascript.

  The service must run with a token: it refuses private addresses, including
  redirects to them, only when it has one.
  """

  alias MangaWatcher.Manga.Downloader
  alias MangaWatcher.Manga.UrlGuard

  @behaviour Downloader

  @page_timeout 30_000

  @impl true
  def download(url, referer \\ ""), do: url |> fetch(referer: referer) |> Downloader.page_body()

  @doc """
  Same as `MangaWatcher.Manga.Downloader.fetch/2`, except that `headers` of the
  response only have the content type, the service does not return the others.
  """
  @impl true
  def fetch(url, opts \\ []) do
    with {:ok, config} <- config(),
         :ok <- guard(url, opts[:guard]) do
      request(url, opts[:referer], config)
    end
  end

  defp config do
    case Application.get_env(:manga_watcher, __MODULE__, []) |> Map.new() do
      %{url: url, token: token} when is_binary(url) and is_binary(token) ->
        {:ok, %{url: url, token: token}}

      _ ->
        {:error, "the browser is not configured, set BROWSER_URL and BROWSER_TOKEN"}
    end
  end

  defp guard(url, true) do
    with {:error, reason} <- UrlGuard.check(url) do
      {:error, %UrlGuard.BlockedError{url: url, reason: reason}}
    end
  end

  defp guard(_url, _guard), do: :ok

  defp request(url, referer, config) do
    [
      base_url: config.url,
      url: "/v1/html",
      auth: {:bearer, config.token},
      json: job(url, referer),
      # the service answers with an error itself when a page takes too long
      receive_timeout: @page_timeout + 5_000,
      # a redirect of the service itself would leak the token
      redirect: false
    ]
    |> Req.post()
    |> case do
      {:ok, %{status: 200, body: %{"status" => status, "content" => content} = page}} ->
        {:ok,
         %{
           status: status,
           url: page["url"] || url,
           headers: %{"content-type" => List.wrap(page["content_type"])},
           body: content
         }}

      {:ok, %{body: %{"error" => %{"code" => code, "message" => message}}}} ->
        {:error, "browser error: #{code}, #{message}"}

      {:ok, %{status: status}} ->
        {:error, "unexpected browser response: #{status}"}

      {:error, e} ->
        {:error, e}
    end
  end

  defp job(url, referer) do
    %{
      url: url,
      json: true,
      user_agent: Downloader.user_agent(),
      headers: if(referer in [nil, ""], do: %{}, else: %{"Referer" => referer}),
      javascript: false,
      block: ["image", "font", "style", "script", "media"],
      wait_until: "domcontentloaded",
      timeout_ms: @page_timeout
    }
  end
end
