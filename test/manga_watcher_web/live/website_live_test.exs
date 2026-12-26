defmodule MangaWatcherWeb.WebsiteLiveTest do
  use MangaWatcherWeb.ConnCase

  import Phoenix.LiveViewTest
  import MangaWatcher.SeriesFixtures

  @create_attrs %{
    base_url: "http://some.base.url",
    title_regex: "some title_regex",
    links_regex: "some links_regex",
    preview_regex: "some preview_regex"
  }
  @update_attrs %{
    base_url: "https://some.updated.base.url",
    title_regex: "some updated title_regex",
    links_regex: "some updated links_regex",
    preview_regex: "some updated preview_regex",
    use_browser: true
  }
  @invalid_attrs %{base_url: nil, title_regex: nil, links_regex: nil, preview_regex: nil}

  defp create_website(_) do
    website = website_fixture()
    %{website: website}
  end

  describe "Index" do
    setup [:create_website, :register_and_log_in_user]

    test "lists all websites", %{conn: conn, website: website} do
      {:ok, _index_live, html} = live(conn, ~p"/websites")

      assert html =~ "Websites"
      assert html =~ website.base_url
      assert html =~ "Unused"
    end

    test "lists correct status for website", %{conn: conn, website: website} do
      _manga = manga_fixture(%{url: "https://" <> website.base_url <> "/path"})
      {:ok, _index_live, html} = live(conn, ~p"/websites")

      assert html =~ "Websites"
      assert html =~ website.base_url
      assert html =~ "Healthy"
    end

    test "saves new website", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/websites")

      assert index_live |> element("a", "Create") |> render_click() =~
               "Title selector"

      assert_patch(index_live, ~p"/websites/new")

      assert index_live
             |> form("#website-form", website: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert index_live
             |> form("#website-form", website: @create_attrs)
             |> render_submit()

      assert_patch(index_live, ~p"/websites")

      html = render(index_live)
      assert html =~ "Website created successfully"
      assert html =~ "some.base.url"
    end

    test "hides errors of inputs that were not touched yet", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/websites/new")

      params =
        for field <- ~w(title_regex links_regex preview_regex),
            name <- [field, "_unused_" <> field],
            into: %{"base_url" => "h"},
            do: {name, ""}

      change = &(index_live |> element("#website-form") |> render_change(%{"website" => &1}))

      refute change.(params) =~ "can&#39;t be blank"
      assert change.(Map.delete(params, "_unused_title_regex")) =~ "can&#39;t be blank"
    end

    test "updates website in listing", %{conn: conn, website: website} do
      {:ok, index_live, _html} = live(conn, ~p"/websites")

      assert index_live |> element("#websites-#{website.id} a", "Edit") |> render_click() =~
               "Edit Website"

      assert_patch(index_live, ~p"/websites/#{website}/edit")

      assert index_live
             |> form("#website-form", website: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert index_live
             |> form("#website-form", website: @update_attrs)
             |> render_submit()

      assert_patch(index_live, ~p"/websites")

      html = render(index_live)
      assert html =~ "Website updated successfully"
      assert html =~ "some.updated.base.url"
      assert MangaWatcher.Series.get_website!(website.id).use_browser
    end

    test "deletes website in listing", %{conn: conn, website: website} do
      {:ok, index_live, _html} = live(conn, ~p"/websites")

      assert index_live |> element("#websites-#{website.id} a", "Delete") |> render_click()
      refute has_element?(index_live, "#websites-#{website.id}")
    end
  end
end
