defmodule MangaWatcher.Series.LockedChaptersTest do
  use ExUnit.Case, async: true

  alias MangaWatcher.Series.LockedChapters

  test "collects distinct chapters from the first capture" do
    assert LockedChapters.extract!("ch12a ch12b ch23b", "ch([0-9]+)([ab])") ==
             MapSet.new([12, 23])
  end

  test "rejects oversized patterns both on save and during unsaved previews" do
    pattern = String.duplicate("x", 256)
    assert {:error, reason} = LockedChapters.validate(pattern)
    assert_raise ArgumentError, reason, fn -> LockedChapters.extract!("page", pattern) end
  end

  test "limits page size only when a locked selector is configured" do
    page = :binary.copy("x", 2 * 1024 * 1024 + 1)
    assert LockedChapters.extract!(page, nil) == MapSet.new()

    assert_raise ArgumentError, ~r/page exceeds/, fn ->
      LockedChapters.extract!(page, "(1)")
    end
  end

  test "reports exhausted backtracking limits instead of returning no matches" do
    page = String.duplicate("1", 32) <> "!"

    assert_raise ArgumentError, ~r/match limits/, fn ->
      LockedChapters.extract!(page, "^(1+)+$")
    end
  end
end
