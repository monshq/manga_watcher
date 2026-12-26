defmodule MangaWatcher.Series.Website do
  use Ecto.Schema
  import Ecto.Changeset

  alias MangaWatcher.Repo
  alias MangaWatcher.Series.LockedChapters
  alias MangaWatcher.Utils

  schema "websites" do
    field :base_url, :string
    field :title_regex, :string
    field :links_regex, :string
    field :preview_regex, :string
    # regex over the raw page html capturing numbers of chapters that are not
    # readable yet (early access), they are ignored when finding the last chapter
    field :locked_regex, :string
    # pages are downloaded with MangaWatcher.Manga.BrowserDownloader, previews are not
    field :use_browser, :boolean, default: false

    timestamps()
  end

  @doc false
  def changeset(website, attrs) do
    website
    |> cast(attrs, [
      :base_url,
      :title_regex,
      :links_regex,
      :preview_regex,
      :locked_regex,
      :use_browser
    ])
    |> validate_required([:base_url, :title_regex, :links_regex, :preview_regex, :use_browser])
    |> validate_change(:locked_regex, &validate_regex/2)
    |> normalize_url()
    |> unsafe_validate_unique(:base_url, Repo)
    |> unique_constraint(:base_url)
  end

  defp validate_regex(field, value) do
    case LockedChapters.validate(value) do
      :ok -> []
      {:error, reason} -> [{field, reason}]
    end
  end

  defp normalize_url(changeset) do
    url = changeset |> get_field(:base_url)

    if url do
      cast(changeset, %{base_url: Utils.normalize_host(url)}, [:base_url])
    else
      changeset
    end
  end
end
