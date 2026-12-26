defmodule MangaWatcherWeb.MangaLive.MangaComponent do
  use MangaWatcherWeb, :html

  alias MangaWatcher.PreviewUploader
  alias MangaWatcher.Series
  alias MangaWatcher.Series.Manga
  alias MangaWatcher.UserMangas

  def edit_button(assigns) do
    ~H"""
    <.link patch={~p"/mangas/#{@manga}/edit"} phx-click={JS.push_focus()}>
      <button
        type="button"
        class="inline-flex items-center gap-x-2 text-sm font-semibold rounded-lg border border-transparent text-gray-400 disabled:opacity-50 disabled:pointer-events-none dark:text-gray-500 dark:focus:outline-none dark:focus:ring-1 dark:focus:ring-gray-600"
      >
        Edit
      </button>
    </.link>
    """
  end

  def manga_chapters(assigns) do
    assigns = assign(assigns, :state, UserMangas.manga_state(assigns.manga, assigns.user_id))

    ~H"""
    <%= case @state do %>
      <% :broken -> %>
        <span class="text-red-500 dark:text-red-500 font-bold">
          {last_read_chapter(@manga, @user_id)} / {@manga.last_chapter}
        </span>
      <% :read -> %>
        <span class="text-gray-400 dark:text-gray-500">
          {last_read_chapter(@manga, @user_id)} / {@manga.last_chapter}
        </span>
      <% state when state in [:unread, :dormant] -> %>
        <span class="text-green-600 dark:text-green-300 font-bold">
          {last_read_chapter(@manga, @user_id)} / {@manga.last_chapter}
        </span>
    <% end %>
    """
  end

  @doc """
  Emoji markers shown on their own line below the chapter count.
  """
  def manga_markers(assigns) do
    assigns = assign(assigns, :markers, markers(assigns.manga))

    ~H"""
    <span :if={@markers != []}>{Enum.join(@markers, " ")}</span>
    """
  end

  # tags the updater maintains, in display order
  @tag_markers [{"dormant", "💤"}, {"stale", "⏳"}]

  defp markers(%Manga{} = manga) do
    tag_names = Series.load_manga_tags(manga).tags |> Enum.map(& &1.name)

    for {tag, marker} <- @tag_markers, tag in tag_names, do: marker
  end

  def last_read_chapter(%Manga{} = manga, user_id) do
    UserMangas.user_manga!(manga, user_id).last_read_chapter
  end

  attr :id, :string, required: true
  attr :manga, Manga, required: true
  attr :user_id, :integer, required: true

  def manga_card(assigns) do
    ~H"""
    <card id={@id} class="bg-base-2 flex flex-row">
      <.link
        target="_blank"
        href={@manga.url}
        class="basis-[30%] grow-0 shrink-0 mr-3 flex aspect-[10/14]"
      >
        <img
          src={PreviewUploader.url(@manga.preview, :thumb)}
          loading="lazy"
          decoding="async"
          class="object-cover"
          data-fallback={~p"/images/default_preview.jpg"}
        />
      </.link>
      <div class="grow flex flex-col justify-between">
        <div class="card-info">
          <.link target="_blank" href={@manga.url} class="font-medium dark:text-white">
            {@manga.name}
          </.link>
          <dl class="">
            <dd>
              <.manga_chapters manga={@manga} user_id={@user_id} />
            </dd>
            <dd>
              <.manga_markers manga={@manga} />
            </dd>
          </dl>
        </div>
        <div class="mb-2 mr-2 flex justify-end md:gap-4 gap-1 flex-row whitespace-nowrap">
          <%= if @manga.last_chapter != last_read_chapter(@manga, @user_id) do %>
            <button
              type="button"
              phx-click="mark_as_read"
              phx-value-id={@manga.id}
              class="mark-as-read grid items-center text-sm font-semibold rounded-lg border border-transparent phx-click-loading:pointer-events-none text-blue-800 hover:text-blue-800 disabled:opacity-50 disabled:pointer-events-none dark:text-blue-500 dark:hover:text-blue-400 dark:focus:outline-none dark:focus:ring-1 dark:focus:ring-gray-600"
            >
              <span class="col-start-1 row-start-1 phx-click-loading:invisible">
                ✔️ Mark as read
              </span>
              <span class="invisible col-start-1 row-start-1 inline-flex items-center justify-center gap-x-1.5 phx-click-loading:visible">
                <.icon name="hero-arrow-path" class="h-4 w-4 animate-spin" /> Saving
              </span>
            </button>
          <% end %>
          <.edit_button manga={@manga} />
        </div>
      </div>
    </card>
    """
  end
end
