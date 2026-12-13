defmodule MangaWatcherWeb.LiveSocketSerializer do
  @moduledoc """
  Wraps `Phoenix.Socket.V2.JSONSerializer` to log `push_noop` replies on
  LiveView events (empty `%{}` `:ok` replies, such as when a targeted
  component CID no longer exists on the server or an event produces no diff).
  """

  @behaviour Phoenix.Socket.Serializer

  use GenServer

  alias Phoenix.Socket.{Message, Reply}
  alias Phoenix.Socket.V2.JSONSerializer

  require Logger

  @table __MODULE__

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, :ok, name: __MODULE__)
  end

  @impl GenServer
  def init(:ok) do
    :ets.new(@table, [
      :named_table,
      :public,
      :set,
      read_concurrency: true,
      write_concurrency: true
    ])

    {:ok, nil}
  end

  @impl Phoenix.Socket.Serializer
  defdelegate fastlane!(msg), to: JSONSerializer

  @impl Phoenix.Socket.Serializer
  def decode!(raw_message, opts) do
    msg = JSONSerializer.decode!(raw_message, opts)
    track_incoming(msg)
    msg
  end

  @impl Phoenix.Socket.Serializer
  def encode!(%Reply{topic: "lv:" <> _ = topic, ref: ref} = reply) when is_binary(ref) do
    case pop_event(topic, ref) do
      %{event: event, cid: cid} when reply.status == :ok and reply.payload == %{} ->
        Logger.warning(
          "live_view push_noop event=#{inspect(event)} cid=#{inspect(cid)} topic=#{topic} ref=#{ref}"
        )

      _ ->
        :ok
    end

    JSONSerializer.encode!(reply)
  end

  def encode!(%Message{topic: "lv:" <> _ = topic, event: "phx_error"} = msg) do
    clear_topic(topic)
    JSONSerializer.encode!(msg)
  end

  def encode!(msg) do
    JSONSerializer.encode!(msg)
  end

  defp track_incoming(%Message{
         topic: "lv:" <> _ = topic,
         event: "event",
         ref: ref,
         payload: payload
       })
       when is_binary(ref) and is_map(payload) do
    if table_ready?() do
      :ets.insert(@table, {{topic, ref}, %{event: payload["event"], cid: payload["cid"]}})
    end
  end

  defp track_incoming(%Message{topic: "lv:" <> _ = topic, event: event})
       when event in ["phx_join", "phx_leave"] do
    clear_topic(topic)
  end

  defp track_incoming(_msg), do: :ok

  defp pop_event(topic, ref) do
    if table_ready?() do
      case :ets.take(@table, {topic, ref}) do
        [{_, info}] -> info
        [] -> nil
      end
    end
  end

  defp clear_topic(topic) do
    if table_ready?() do
      :ets.match_delete(@table, {{topic, :_}, :_})
    end
  end

  defp table_ready?, do: :ets.whereis(@table) != :undefined
end
