defmodule MangaWatcherWeb.MangaLive.FormComponent do
  use MangaWatcherWeb, :live_component

  alias MangaWatcher.Series
  alias MangaWatcher.Manga.Creator
  alias MangaWatcher.PreviewUploader
  alias MangaWatcher.Series.UserManga

  @impl true
  def render(assigns) do
    ~H"""
    <div>
      <header class="mb-5 flex gap-4 pr-10">
        <img
          :if={@action == :edit}
          src={PreviewUploader.url(@manga.preview, :thumb)}
          data-fallback={~p"/images/default_preview.jpg"}
          alt=""
          class="h-[4.5rem] w-[3.25rem] flex-none object-cover"
        />
        <div class="min-w-0">
          <h2 id="manga-modal-title" class="text-lg font-semibold leading-6 text-primary">
            {if @action == :edit, do: @manga.name, else: "Add manga"}
          </h2>
          <p :if={@action == :edit} class="mt-1 text-sm text-gray-600 dark:text-gray-400">
            {host(@manga)},
            <span class="whitespace-nowrap">latest chapter {@manga.last_chapter}</span>
          </p>
        </div>
      </header>

      <.form
        for={@form}
        id="manga-form"
        class="space-y-5"
        phx-target={@myself}
        phx-change="validate"
        phx-auto-recover="recover"
        phx-submit="save"
      >
        <.inputs_for :let={um_form} :if={@action == :edit} field={@form[:user_mangas]}>
          <div class="flex items-end gap-3">
            <div class="w-32">
              <.input
                field={um_form[:last_read_chapter]}
                label="Last read chapter"
                inputmode="numeric"
                autocomplete="off"
              />
            </div>
            <button
              :if={to_string(um_form[:last_read_chapter].value) != to_string(@manga.last_chapter)}
              id="set-latest-chapter"
              type="button"
              phx-click={
                JS.dispatch("mw:set-value",
                  to: "##{um_form[:last_read_chapter].id}",
                  detail: %{value: @manga.last_chapter}
                )
              }
              class="py-2.5 text-sm font-semibold text-accent hover:underline dark:text-accent-light"
            >
              Set to {@manga.last_chapter}
            </button>
          </div>
        </.inputs_for>

        <.input
          :if={@action == :new}
          field={@form[:url]}
          label="URL"
          hint="The page with the list of chapters. The name and the cover are taken from it."
          inputmode="url"
          autocomplete="off"
          autocapitalize="off"
        />

        <.tag_input
          tags={@tags}
          known_tags={@known_tags}
          query={@tag_query}
          error={@tag_error}
          target={@myself}
        />

        <%= if @action == :edit do %>
          <.input field={@form[:name]} label="Name" autocomplete="off" />
          <.input
            field={@form[:url]}
            label="URL"
            inputmode="url"
            autocomplete="off"
            autocapitalize="off"
          />
        <% end %>

        <footer class="-mx-5 flex flex-wrap items-center gap-2 border-t border-gray-300 px-5 pt-4 dark:border-slate-700 sm:-mx-7 sm:px-7">
          <%= if @action == :edit do %>
            <.button
              type="button"
              variant={:danger}
              class="-ml-3"
              data-confirm={"Delete “#{@manga.name}” from your list?"}
              phx-click="delete"
              phx-value-id={@manga.id}
            >
              Delete
            </.button>
            <.button
              type="button"
              variant={:secondary}
              class="ml-auto"
              phx-click="rescan"
              phx-value-id={@manga.id}
            >
              <span class="phx-click-loading:hidden">Rescan</span>
              <span class="hidden items-center gap-x-1.5 phx-click-loading:inline-flex">
                <.icon name="hero-arrow-path" class="h-4 w-4 animate-spin" />
                <span>Checking<span class="hidden sm:inline">{" " <> host(@manga)}</span>…</span>
              </span>
            </.button>
            <.button type="submit" phx-disable-with="Saving…">Save</.button>
          <% else %>
            <.button type="submit" class="ml-auto" phx-disable-with="Loading the page…">
              Add manga
            </.button>
          <% end %>
        </footer>
      </.form>
    </div>
    """
  end

  attr :tags, :list, required: true
  attr :known_tags, :list, required: true
  attr :query, :string, required: true
  attr :error, :string, required: true
  attr :target, :any, required: true

  defp tag_input(assigns) do
    assigns = assign(assigns, :options, tag_options(assigns))

    ~H"""
    <div id="manga-tags" phx-hook="TagInput" phx-target={@target}>
      <.label for="manga-tag-query">Tags</.label>
      <input type="hidden" name="manga[tags]" value={Enum.join(@tags, ", ")} />
      <ul :if={@tags != []} class="mt-1.5 flex flex-wrap gap-1.5">
        <li
          :for={tag <- @tags}
          class="inline-flex max-w-full items-center rounded-full bg-gray-300 pl-3 text-sm text-gray-800 dark:bg-slate-700 dark:text-gray-100"
        >
          <span class="truncate">{tag}</span>
          <span
            :if={tag not in @known_tags}
            class="ml-1.5 text-xs font-semibold text-emerald-700 dark:text-emerald-300"
          >
            new
          </span>
          <button
            type="button"
            phx-click="remove_tag"
            phx-value-name={tag}
            phx-target={@target}
            aria-label={"Remove tag #{tag}"}
            class="flex h-8 w-8 flex-none items-center justify-center opacity-60 hover:opacity-100"
          >
            <.icon name="hero-x-mark-mini" class="h-4 w-4" />
          </button>
        </li>
      </ul>
      <input
        type="text"
        id="manga-tag-query"
        name="tag_query"
        value={@query}
        placeholder="Add a tag"
        autocomplete="off"
        autocapitalize="off"
        spellcheck="false"
        phx-debounce="100"
        class={["field mt-1.5 block w-full", @error && "field-invalid"]}
      />
      <div
        :if={@options != []}
        id="manga-tag-options"
        class="mt-1 overflow-hidden rounded-lg border border-gray-300 dark:border-slate-700"
      >
        <button
          :for={{{kind, name}, index} <- Enum.with_index(@options)}
          type="button"
          data-tag-option
          phx-click="add_tag"
          phx-value-name={name}
          phx-target={@target}
          class={[
            "block w-full truncate px-3 py-2 text-left text-sm text-primary hover:bg-accent/20",
            index == 0 && "bg-accent/10"
          ]}
        >
          <span :if={kind == :new}>Create new tag </span><span class="font-semibold">{name}</span>
        </button>
      </div>
      <.error :if={@error}>{@error}</.error>
    </div>
    """
  end

  # What the typed text can mean, Enter picks the first one.
  defp tag_options(%{query: query, tags: tags, known_tags: known_tags}) do
    query = String.trim(query)
    search = String.downcase(query)

    matches =
      known_tags
      |> Enum.filter(&(&1 not in tags and String.contains?(String.downcase(&1), search)))
      |> Enum.sort_by(&{String.downcase(&1) != search, not String.starts_with?(&1, search), &1})
      |> Enum.take(5)

    cond do
      query == "" -> []
      find_tag(known_tags ++ tags, query) -> Enum.map(matches, &{:known, &1})
      true -> Enum.map(matches, &{:known, &1}) ++ [{:new, query}]
    end
  end

  defp find_tag(tags, name) do
    Enum.find(tags, &(String.downcase(&1) == String.downcase(name)))
  end

  defp parse_tags(text) do
    text |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))
  end

  defp host(manga), do: URI.parse(manga.url).host

  @impl true
  def update(%{manga: manga} = assigns, socket) do
    socket = assign(socket, assigns)

    # the parent re-renders while the form is open, don't drop what was typed
    if socket.assigns[:form] do
      {:ok, socket}
    else
      {:ok,
       socket
       |> assign(tags: tag_names(manga), known_tags: Enum.map(Series.list_tags(), & &1.name))
       |> assign(tag_query: "", tag_error: nil)
       |> assign_form(Series.change_manga(manga))}
    end
  end

  defp tag_names(%{tags: tags}) when is_list(tags), do: Enum.map(tags, & &1.name)
  defp tag_names(_new_manga), do: []

  @impl true
  def handle_event("validate", params, socket) do
    {:noreply, validate(socket, params)}
  end

  # after a reconnect the tags are only known to the browser
  def handle_event("recover", params, socket) do
    socket
    |> assign(:tags, parse_tags(params["manga"]["tags"] || ""))
    |> validate(params)
    |> then(&{:noreply, &1})
  end

  def handle_event("add_tag", %{"name" => names}, socket) do
    {:noreply, names |> parse_tags() |> Enum.reduce(socket, &add_tag(&2, &1))}
  end

  def handle_event("pick_tag", %{"name" => query}, socket) do
    case tag_options(Map.put(socket.assigns, :query, query)) do
      [{_kind, name} | _] -> handle_event("add_tag", %{"name" => name}, socket)
      # already added
      [] -> {:noreply, assign(socket, tag_query: "", tag_error: nil)}
    end
  end

  def handle_event("remove_tag", %{"name" => name}, socket) do
    {:noreply, update(socket, :tags, &List.delete(&1, name))}
  end

  def handle_event("save", %{"manga" => manga_params} = params, socket) do
    pending = String.trim(params["tag_query"] || "")
    known = find_tag(socket.assigns.known_tags, pending)

    cond do
      pending == "" ->
        save_manga(socket, socket.assigns.action, put_tags(manga_params, socket))

      known ->
        socket = add_tag(socket, known)
        save_manga(socket, socket.assigns.action, put_tags(manga_params, socket))

      true ->
        socket
        |> validate(params)
        |> assign(:tag_error, "Create the tag “#{pending}” or clear it before saving")
        |> then(&{:noreply, &1})
    end
  end

  defp validate(socket, %{"manga" => manga_params} = params) do
    changeset =
      case socket.assigns.action do
        :edit -> Series.change_manga(socket.assigns.manga, manga_params)
        :new -> Series.validate_new_manga(manga_params)
      end

    socket
    |> assign(tag_query: params["tag_query"] || "", tag_error: nil)
    |> assign_form(Map.put(changeset, :action, :validate))
  end

  defp add_tag(socket, name) do
    %{tags: tags, known_tags: known_tags} = socket.assigns
    name = find_tag(known_tags, name) || name
    tags = if find_tag(tags, name), do: tags, else: tags ++ [name]

    assign(socket, tags: tags, tag_query: "", tag_error: nil)
  end

  defp put_tags(params, socket), do: Map.put(params, "tags", Enum.join(socket.assigns.tags, ","))

  defp save_manga(socket, :edit, params) do
    case Series.update_manga(socket.assigns.manga, params) do
      {:ok, manga} ->
        notify_parent({:saved, manga})

        {:noreply,
         socket
         |> put_flash(:info, "Manga updated successfully")
         |> push_patch(to: socket.assigns.patch)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  defp save_manga(socket, :new, manga_params) do
    params = %{url: manga_params["url"], tags: manga_params["tags"]}

    case Creator.add_for_user(socket.assigns.current_user.id, params) do
      {:ok, user_manga} ->
        notify_parent({:saved, user_manga.manga})

        {:noreply,
         socket
         |> put_flash(:info, "Manga created successfully")
         |> push_patch(to: socket.assigns.patch)}

      {:error, %Ecto.Changeset{data: %UserManga{}}} ->
        manga_params
        |> Series.validate_new_manga()
        |> Ecto.Changeset.add_error(:url, "is already in your list")
        |> Map.put(:action, :insert)
        |> then(&{:noreply, assign_form(socket, &1)})

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    assign(socket, :form, to_form(changeset))
  end

  defp notify_parent(msg), do: send(self(), {__MODULE__, msg})
end
