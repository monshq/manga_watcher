defmodule MangaWatcher.Manga.DownloaderTest do
  use ExUnit.Case, async: true
  import Plug.Conn

  alias MangaWatcher.Manga.Downloader

  defp serve(handler) do
    test = self()

    plug = fn conn, _opts ->
      send(test, {:request, conn})
      handler.(conn)
    end

    pid = start_supervised!({Bandit, plug: plug, ip: {127, 0, 0, 1}, port: 0, startup_log: false})
    {:ok, {_, port}} = ThousandIsland.listener_info(pid)
    "http://127.0.0.1:#{port}"
  end

  test "returns {:ok, body} on 200 response without referer" do
    base = serve(&send_resp(&1, 200, "fake-body"))

    assert Downloader.download(base <> "/download") == {:ok, "fake-body"}
    assert_received {:request, conn}
    assert get_req_header(conn, "referer") == [""]
    assert get_req_header(conn, "user-agent") == ["MangaWatcher/1.0.0"]
  end

  test "returns {:ok, body} on 200 response with custom referer" do
    custom_referer = "http://example.com/chap1"
    base = serve(&send_resp(&1, 200, "body-with-referer"))

    assert Downloader.download(base <> "/download", custom_referer) == {:ok, "body-with-referer"}
    assert_received {:request, conn}
    assert get_req_header(conn, "referer") == [custom_referer]
    assert get_req_header(conn, "user-agent") == ["MangaWatcher/1.0.0"]
  end

  test "returns error tuple on non-200 status" do
    base = serve(&send_resp(&1, 404, "not found"))
    assert Downloader.download(base <> "/missing") == {:error, "wrong response code: 404"}
  end

  @tag :capture_log
  test "catches exceptions and returns {:error, exception}" do
    assert match?({:error, %_{}}, Downloader.download("http://invalid.invalid"))
  end

  describe "fetch/2" do
    test "returns the response for any status" do
      base =
        serve(fn conn ->
          conn
          |> put_resp_header("cf-mitigated", "challenge")
          |> send_resp(403, "Just a moment...")
        end)

      url = base <> "/manga"

      assert {:ok, %{status: 403, url: ^url, body: "Just a moment...", headers: headers}} =
               Downloader.fetch(url)

      assert headers["cf-mitigated"] == ["challenge"]
    end

    test "returns the url after redirects and sends the referer" do
      base =
        serve(fn
          %{method: "GET", request_path: "/old"} = conn ->
            conn |> put_resp_header("location", "/new") |> send_resp(301, "")

          %{method: "GET", request_path: "/new"} = conn ->
            send_resp(conn, 200, "moved")
        end)

      assert {:ok, %{status: 200, url: url, body: "moved"}} =
               Downloader.fetch(base <> "/old", referer: "https://example.com")

      assert url == base <> "/new"
      assert_received {:request, %{request_path: "/new"} = conn}
      assert get_req_header(conn, "referer") == ["https://example.com"]
    end

    test "with guard rejects private addresses without sending a request" do
      base = serve(&send_resp(&1, 200, ""))

      assert {:error, %MangaWatcher.Manga.UrlGuard.BlockedError{}} =
               Downloader.fetch(base <> "/", guard: true)

      refute_received {:request, _}
    end
  end
end
