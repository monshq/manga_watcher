defmodule MangaWatcher.Series.LockedChapters do
  @moduledoc false

  # Bound compilation and matching for both saved selectors and unsaved previews.
  @max_pattern_bytes 255
  @max_page_bytes 2 * 1024 * 1024

  def validate(pattern) do
    case scan("", pattern) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  def extract!(_page, pattern) when pattern in [nil, ""], do: MapSet.new()

  def extract!(page, pattern) do
    case scan(page, pattern) do
      {:ok, matches} ->
        MapSet.new(matches, fn
          [{_, 0}] ->
            raise ArgumentError, "locked regex must capture the chapter number in a group"

          [{start, length}] ->
            page |> binary_part(start, length) |> String.to_integer()
        end)

      {:error, reason} ->
        raise ArgumentError, reason
    end
  end

  defp scan(_page, pattern) when byte_size(pattern) > @max_pattern_bytes,
    do: {:error, "locked regex exceeds #{@max_pattern_bytes} bytes"}

  defp scan(page, _pattern) when byte_size(page) > @max_page_bytes,
    do: {:error, "page exceeds the 2 MiB locked regex limit"}

  defp scan(page, pattern) do
    # Report exhausted limits so a failed scan never marks locked chapters as free.
    case :re.run(page, pattern, [
           :global,
           :report_errors,
           {:capture, [1], :index},
           match_limit: 100_000,
           match_limit_recursion: 1_000
         ]) do
      :nomatch -> {:ok, []}
      {:match, matches} -> {:ok, matches}
      {:error, {:compile, {reason, at}}} -> {:error, "is not a valid regex: #{reason} at #{at}"}
      {:error, _limit} -> {:error, "locked regex exceeded its match limits"}
    end
  end
end
