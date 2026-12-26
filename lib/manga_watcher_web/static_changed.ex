defmodule MangaWatcherWeb.StaticChanged do
  @moduledoc """
  Detects pages that were opened before a deploy: they reconnect and get the new
  markup, but still use the old styles and scripts. The app layout asks such pages
  to reload.
  """

  import Phoenix.Component, only: [assign: 3]
  import Phoenix.LiveView, only: [static_changed?: 1]

  def on_mount(:default, _params, _session, socket) do
    {:cont, assign(socket, :static_changed?, static_changed?(socket))}
  end
end
