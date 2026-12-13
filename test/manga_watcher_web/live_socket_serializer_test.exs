defmodule MangaWatcherWeb.LiveSocketSerializerTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureLog

  alias MangaWatcherWeb.LiveSocketSerializer
  alias Phoenix.Socket.{Message, Reply}

  defp decode_event(topic, ref, event, cid \\ nil) do
    payload = %{"type" => "click", "event" => event, "value" => %{}}
    payload = if cid, do: Map.put(payload, "cid", cid), else: payload
    raw = Jason.encode!(["1", ref, topic, "event", payload])
    LiveSocketSerializer.decode!(raw, opcode: :text)
  end

  test "logs warning when a LiveView event receives a push_noop reply" do
    topic = "lv:phx-noop-test"
    decode_event(topic, "10", "mark_as_read", 42)

    reply = %Reply{topic: topic, join_ref: "1", ref: "10", status: :ok, payload: %{}}

    log =
      capture_log([level: :warning], fn ->
        assert {:socket_push, :text, _} = LiveSocketSerializer.encode!(reply)
      end)

    assert log =~ ~s(live_view push_noop event="mark_as_read" cid=42 topic=#{topic} ref=10)
  end

  test "does not log when a LiveView event receives a diff reply" do
    topic = "lv:phx-diff-test"
    decode_event(topic, "11", "mark_as_read")

    reply = %Reply{
      topic: topic,
      join_ref: "1",
      ref: "11",
      status: :ok,
      payload: %{diff: %{"0" => "ok"}}
    }

    log =
      capture_log([level: :warning], fn ->
        assert {:socket_push, :text, _} = LiveSocketSerializer.encode!(reply)
      end)

    assert log == ""
  end

  test "does not log empty replies for non-event messages" do
    topic = "lv:phx-leave-test"
    raw = Jason.encode!(["1", "12", topic, "cids_will_destroy", %{"cids" => [1]}])
    LiveSocketSerializer.decode!(raw, opcode: :text)

    reply = %Reply{topic: topic, join_ref: "1", ref: "12", status: :ok, payload: %{}}

    log =
      capture_log([level: :warning], fn ->
        assert {:socket_push, :text, _} = LiveSocketSerializer.encode!(reply)
      end)

    assert log == ""
  end

  test "clears tracked events on phx_error" do
    topic = "lv:phx-error-test"
    decode_event(topic, "13", "mark_as_read", 7)

    LiveSocketSerializer.encode!(%Message{
      topic: topic,
      join_ref: "1",
      ref: nil,
      event: "phx_error",
      payload: %{}
    })

    reply = %Reply{topic: topic, join_ref: "1", ref: "13", status: :ok, payload: %{}}

    log =
      capture_log([level: :warning], fn ->
        LiveSocketSerializer.encode!(reply)
      end)

    assert log == ""
  end
end
