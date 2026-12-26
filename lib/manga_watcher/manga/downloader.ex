defmodule MangaWatcher.Manga.Downloader do
  alias MangaWatcher.Manga.UrlGuard

  @type response :: %{
          status: non_neg_integer(),
          url: String.t(),
          headers: %{optional(String.t()) => [String.t()]},
          body: term()
        }

  @user_agent "MangaWatcher/1.0.0"

  @behaviour __MODULE__
  @callback download(url :: String.t()) :: {:ok, binary()} | {:error, term()}
  @callback download(url :: String.t(), referer :: String.t()) ::
              {:ok, binary()} | {:error, term()}
  @callback fetch(url :: String.t(), opts :: keyword()) :: {:ok, response()} | {:error, term()}

  @spec download(String.t(), String.t()) :: {:ok, binary} | {:error, atom}
  def download(url, referer \\ "") do
    url |> fetch(referer: referer) |> page_body()
  end

  @doc "Turns a `fetch/2` result into a `download/2` one."
  def page_body({:ok, %{status: 200, body: body}}), do: {:ok, body}
  def page_body({:ok, %{status: status}}), do: {:error, "wrong response code: #{status}"}
  def page_body({:error, e}), do: {:error, e}

  def user_agent, do: @user_agent

  @doc """
  Performs the same request as `download/2`, but returns the whole response
  regardless of its status. `url` in the response is the one after redirects.

  Options:
    * `:referer` - value of the Referer header, empty by default
    * `:guard` - reject urls (including redirects) pointing to private addresses
  """
  @spec fetch(String.t(), keyword()) :: {:ok, response()} | {:error, term()}
  def fetch(url, opts \\ []) do
    request =
      Req.new(
        url: url,
        headers: [{"Referer", opts[:referer] || ""}, {"User-Agent", @user_agent}],
        redirect_trusted: true
      )

    request =
      if opts[:guard] do
        Req.Request.append_request_steps(request, url_guard: &UrlGuard.req_step/1)
      else
        request
      end

    case Req.run(request) do
      {request, %Req.Response{} = resp} ->
        {:ok,
         %{
           status: resp.status,
           url: URI.to_string(request.url),
           headers: resp.headers,
           body: resp.body
         }}

      {_request, exception} ->
        {:error, exception}
    end
  rescue
    e -> {:error, e}
  end
end
