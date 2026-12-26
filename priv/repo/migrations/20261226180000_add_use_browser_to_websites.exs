defmodule MangaWatcher.Repo.Migrations.AddUseBrowserToWebsites do
  use Ecto.Migration

  def change do
    alter table(:websites) do
      add :use_browser, :boolean, null: false, default: false
    end
  end
end
