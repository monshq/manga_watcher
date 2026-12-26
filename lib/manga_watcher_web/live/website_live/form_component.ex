defmodule MangaWatcherWeb.WebsiteLive.FormComponent do
  use MangaWatcherWeb, :live_component

  alias MangaWatcher.Series

  @impl true
  def render(assigns) do
    ~H"""
    <div>
      <h2 id="website-modal-title" class="mb-5 pr-10 text-lg font-semibold leading-6 text-primary">
        {@title}
      </h2>

      <.form
        for={@form}
        id="website-form"
        class="space-y-5"
        phx-target={@myself}
        phx-change="validate"
        phx-submit="save"
      >
        <.input
          field={@form[:base_url]}
          label="Website host"
          placeholder="asurascans.com"
          inputmode="url"
          autocomplete="off"
          autocapitalize="off"
        />
        <.selector_input
          field={@form[:title_regex]}
          label="Title selector"
          hint="CSS selector of the manga name, has to match one element."
        />
        <.selector_input
          field={@form[:links_regex]}
          label="Chapter links selector"
          hint="CSS selector of the links in the list of chapters."
        />
        <.selector_input
          field={@form[:preview_regex]}
          label="Cover selector"
          hint="CSS selector of the cover image, has to match one element."
        />
        <.selector_input
          field={@form[:locked_regex]}
          label="Locked chapters regex (optional)"
          hint="Captures the numbers of chapters that can't be read yet from the page source."
        />
        <.input
          field={@form[:use_browser]}
          type="checkbox"
          label="Download pages with the browser"
          hint="For websites that block the app."
        />
        <footer class="-mx-5 flex justify-end border-t border-gray-300 px-5 pt-4 dark:border-slate-700 sm:-mx-7 sm:px-7">
          <.button type="submit" phx-disable-with="Saving…">Save</.button>
        </footer>
      </.form>
    </div>
    """
  end

  attr :field, Phoenix.HTML.FormField, required: true
  attr :label, :string, required: true
  attr :hint, :string, required: true

  defp selector_input(assigns) do
    ~H"""
    <.input
      field={@field}
      label={@label}
      hint={@hint}
      class="font-mono"
      autocomplete="off"
      autocapitalize="off"
      spellcheck="false"
    />
    """
  end

  @impl true
  def update(%{website: website} = assigns, socket) do
    changeset = Series.change_website(website)

    {:ok,
     socket
     |> assign(assigns)
     |> assign_form(changeset)}
  end

  @impl true
  def handle_event("validate", %{"website" => website_params}, socket) do
    changeset =
      socket.assigns.website
      |> Series.change_website(website_params)
      |> Map.put(:action, :validate)

    {:noreply, assign_form(socket, changeset)}
  end

  def handle_event("save", %{"website" => website_params}, socket) do
    save_website(socket, socket.assigns.action, website_params)
  end

  defp save_website(socket, :edit, website_params) do
    case Series.update_website(socket.assigns.website, website_params) do
      {:ok, website} ->
        notify_parent({:saved, website})

        {:noreply,
         socket
         |> put_flash(:info, "Website updated successfully")
         |> push_patch(to: socket.assigns.patch)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  defp save_website(socket, :new, website_params) do
    case Series.create_website(website_params) do
      {:ok, website} ->
        notify_parent({:saved, website})

        {:noreply,
         socket
         |> put_flash(:info, "Website created successfully")
         |> push_patch(to: socket.assigns.patch)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    assign(socket, :form, to_form(changeset))
  end

  defp notify_parent(msg), do: send(self(), {__MODULE__, msg})
end
