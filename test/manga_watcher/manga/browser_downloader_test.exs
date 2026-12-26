defmodule MangaWatcher.Manga.BrowserDownloaderTest do
  # changes the application env
  use ExUnit.Case, async: false
  import Plug.Conn

  alias MangaWatcher.Manga.BrowserDownloader
  alias MangaWatcher.Manga.UrlGuard

  @url "https://example.com/manga/1"

  # runs a fake browser service answering with the given status and json
  defp serve(status, response) do
    test = self()

    plug = fn conn, _opts ->
      {:ok, body, conn} = read_body(conn)
      send(test, {:request, conn, Jason.decode!(body)})

      conn
      |> put_resp_content_type("application/json")
      |> send_resp(status, Jason.encode!(response))
    end

    pid = start_supervised!({Bandit, plug: plug, ip: {127, 0, 0, 1}, port: 0, startup_log: false})
    {:ok, {_, port}} = ThousandIsland.listener_info(pid)
    configure(url: "http://127.0.0.1:#{port}", token: "secret")
  end

  defp configure(config) do
    Application.put_env(:manga_watcher, BrowserDownloader, config)
    on_exit(fn -> Application.delete_env(:manga_watcher, BrowserDownloader) end)
  end

  defp page(attrs \\ %{}) do
    Map.merge(
      %{url: @url, status: 200, content_type: "text/html; charset=utf-8", content: "<html>"},
      attrs
    )
  end

  test "asks the service for the page without running its scripts" do
    serve(200, page())

    assert BrowserDownloader.download(@url, "https://example.com") == {:ok, "<html>"}
    assert_received {:request, conn, job}
    assert {conn.method, conn.request_path} == {"POST", "/v1/html"}
    assert get_req_header(conn, "authorization") == ["Bearer secret"]

    assert %{
             "url" => @url,
             "json" => true,
             "javascript" => false,
             "user_agent" => "MangaWatcher/1.0.0",
             "headers" => %{"Referer" => "https://example.com"}
           } = job
  end

  test "fetch/2 returns status and url of the page" do
    serve(200, page(%{status: 403, url: "https://example.com/new", content: "blocked"}))

    assert BrowserDownloader.fetch(@url) ==
             {:ok,
              %{
                status: 403,
                url: "https://example.com/new",
                headers: %{"content-type" => ["text/html; charset=utf-8"]},
                body: "blocked"
              }}

    assert BrowserDownloader.download(@url) == {:error, "wrong response code: 403"}
  end

  test "returns errors of the service" do
    serve(502, %{error: %{code: "dns_failed", message: "no address found"}, request_id: "1"})

    assert BrowserDownloader.fetch(@url) ==
             {:error, "browser error: dns_failed, no address found"}
  end

  test "returns an error for an unexpected response" do
    serve(200, %{hello: "world"})
    assert BrowserDownloader.fetch(@url) == {:error, "unexpected browser response: 200"}
  end

  test "with guard rejects private addresses without calling the service" do
    serve(200, page())

    assert {:error, %UrlGuard.BlockedError{}} =
             BrowserDownloader.fetch("http://127.0.0.1/", guard: true)

    refute_received {:request, _, _}
  end

  test "returns an error when the browser is not configured" do
    assert {:error, "the browser is not configured" <> _} = BrowserDownloader.fetch(@url)
  end
end
