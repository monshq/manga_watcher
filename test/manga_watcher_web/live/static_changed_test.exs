defmodule MangaWatcherWeb.StaticChangedTest do
  # changes the endpoint config
  use MangaWatcherWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias MangaWatcherWeb.Endpoint

  setup do
    previous = Endpoint.config(:cache_static_manifest_latest)
    on_exit(fn -> Phoenix.Config.put(Endpoint, :cache_static_manifest_latest, previous) end)

    Phoenix.Config.put(Endpoint, :cache_static_manifest_latest, %{
      "assets/app.css" => "assets/app-new.css"
    })

    :ok
  end

  defp open_page(conn, stylesheet) do
    conn
    |> put_connect_params(%{"_track_static" => ["http://localhost/assets/#{stylesheet}?vsn=d"]})
    |> live(~p"/users/log_in")
  end

  test "asks a page with old styles to reload", %{conn: conn} do
    {:ok, view, _html} = open_page(conn, "app-old.css")
    assert has_element?(view, "#static-changed[phx-hook=ReloadPage] a", "Reload the page")
  end

  test "leaves a page with current styles alone", %{conn: conn} do
    {:ok, view, _html} = open_page(conn, "app-new.css")
    refute has_element?(view, "#static-changed")
  end
end
