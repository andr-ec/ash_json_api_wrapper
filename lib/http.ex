# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.Http do
  @moduledoc """
  HTTP client using Req for making API requests.
  """

  alias AshJsonApiWrapper.DataLayer.Info

  @doc """
  Makes an HTTP request using the configured Req client for the resource.

  ## Options

    * `:method` - HTTP method (:get, :post, :patch, :put, :delete)
    * `:path` - Request path
    * `:body` - Request body (will be JSON encoded)
    * `:params` - Query parameters
    * `:headers` - Request headers

  Returns `{:ok, response}` or `{:error, reason}`.
  """
  def request(resource, opts) do
    method = Keyword.get(opts, :method, :get)
    path = Keyword.fetch!(opts, :path)
    body = Keyword.get(opts, :body)
    params = Keyword.get(opts, :params, %{})
    headers = Keyword.get(opts, :headers, [])

    request = build_request(resource)

    # Add any additional headers
    request =
      Enum.reduce(headers, request, fn
        {key, value}, req when is_binary(key) ->
          Req.Request.put_header(req, key, value)

        {key, value}, req when is_atom(key) ->
          Req.Request.put_header(req, to_string(key), value)
      end)

    req_opts = [url: path]
    req_opts = if params && params != %{}, do: Keyword.put(req_opts, :params, params), else: req_opts
    req_opts = if body, do: Keyword.put(req_opts, :json, body), else: req_opts

    result =
      case method do
        :get -> Req.get(request, req_opts)
        :post -> Req.post(request, req_opts)
        :patch -> Req.patch(request, req_opts)
        :put -> Req.put(request, req_opts)
        :delete -> Req.delete(request, req_opts)
      end

    case result do
      {:ok, %Req.Response{} = response} ->
        {:ok,
         %{
           status: response.status,
           headers: response.headers,
           body: normalize_body(response.body)
         }}

      {:error, exception} ->
        {:error, exception}
    end
  end

  defp build_request(resource) do
    case Info.req(resource) do
      req_fn when is_function(req_fn, 0) ->
        req_fn.()

      req_module when is_atom(req_module) and not is_nil(req_module) ->
        if function_exported?(req_module, :request, 0) do
          req_module.request()
        else
          raise "Module #{inspect(req_module)} must implement request/0"
        end

      nil ->
        # Build from DSL configuration
        base_url = Info.base_url(resource) || Info.endpoint_base(resource)
        auth = Info.auth(resource)

        Req.new()
        |> AshJsonApiWrapper.Req.attach(base_url: base_url, auth: auth)
    end
  end

  # Normalize body - Req auto-decodes JSON, we need string for existing code
  defp normalize_body(body) when is_map(body) or is_list(body) do
    Jason.encode!(body)
  end

  defp normalize_body(body) when is_binary(body), do: body
  defp normalize_body(nil), do: ""
  defp normalize_body(body), do: to_string(body)

  @doc """
  Makes a streaming HTTP request for SSE or NDJSON responses.

  ## Options

    * `:method` - HTTP method (:get or :post)
    * `:path` - Request path
    * `:body` - Request body (will be JSON encoded)
    * `:params` - Query parameters
    * `:headers` - Request headers
    * `:event_type` - :sse or :ndjson
    * `:callback` - Function to call for each event
    * `:collect` - If true, collect all events and return as list

  Returns `{:ok, events}` when collecting, or `{:ok, :done}` with callback.
  """
  def stream_request(resource, opts) do
    method = Keyword.get(opts, :method, :post)
    path = Keyword.fetch!(opts, :path)
    body = Keyword.get(opts, :body)
    params = Keyword.get(opts, :params, %{})
    headers = Keyword.get(opts, :headers, [])
    event_type = Keyword.get(opts, :event_type, :sse)
    callback = Keyword.get(opts, :callback)
    collect = Keyword.get(opts, :collect, false)

    request = build_request(resource)

    # Add streaming headers
    request =
      request
      |> Req.Request.put_header("accept", "text/event-stream")
      |> Req.Request.put_header("cache-control", "no-cache")

    # Add any additional headers
    request =
      Enum.reduce(headers, request, fn
        {key, value}, req when is_binary(key) ->
          Req.Request.put_header(req, key, value)

        {key, value}, req when is_atom(key) ->
          Req.Request.put_header(req, to_string(key), value)
      end)

    req_opts = [url: path]
    req_opts = if params && params != %{}, do: Keyword.put(req_opts, :params, params), else: req_opts
    req_opts = if body, do: Keyword.put(req_opts, :json, body), else: req_opts

    # Set up streaming handler
    into_handler = build_stream_handler(event_type, callback, collect)
    req_opts = Keyword.put(req_opts, :into, into_handler)

    result =
      case method do
        :get -> Req.get(request, req_opts)
        :post -> Req.post(request, req_opts)
      end

    case result do
      {:ok, %Req.Response{status: status} = response} when status >= 200 and status < 300 ->
        if collect do
          events = response.private[:sse_events] || []
          {:ok, events}
        else
          {:ok, :done}
        end

      {:ok, %Req.Response{status: status} = response} ->
        {:error, "Stream request failed with status #{status}: #{inspect(response.body)}"}

      {:error, exception} ->
        {:error, exception}
    end
  end

  defp build_stream_handler(:sse, callback, collect) do
    cond do
      collect ->
        AshJsonApiWrapper.SSE.collect_events()

      is_function(callback, 1) ->
        AshJsonApiWrapper.SSE.stream_into(callback)

      true ->
        # No callback, just drain the stream
        fn {:data, _data}, acc -> {:cont, acc} end
    end
  end

  defp build_stream_handler(:ndjson, callback, _collect) do
    fn {:data, data}, {req, resp} ->
      buffer = resp.private[:ndjson_buffer] || ""
      events = resp.private[:ndjson_events] || []
      full_text = buffer <> data

      lines = String.split(full_text, "\n")

      {complete_lines, remaining} =
        case List.last(lines) do
          "" -> {Enum.drop(lines, -1), ""}
          partial -> {Enum.drop(lines, -1), partial}
        end

      new_events =
        complete_lines
        |> Enum.reject(&(&1 == ""))
        |> Enum.map(fn line ->
          case Jason.decode(line) do
            {:ok, decoded} -> decoded
            {:error, _} -> %{raw: line}
          end
        end)

      if is_function(callback, 1) do
        Enum.each(new_events, callback)
      end

      new_resp =
        resp
        |> put_in([Access.key(:private), :ndjson_buffer], remaining)
        |> put_in([Access.key(:private), :ndjson_events], events ++ new_events)

      {:cont, {req, new_resp}}
    end
  end

  @doc """
  Makes a file upload request using multipart form data.

  ## Options

    * `:path` - Request path
    * `:file` - File to upload (path string, or map with :path/:content/:filename)
    * `:file_field` - Form field name for file (default: "file")
    * `:params` - Additional form fields
    * `:headers` - Request headers

  Returns `{:ok, response}` or `{:error, reason}`.
  """
  def upload_request(resource, opts) do
    path = Keyword.fetch!(opts, :path)
    file = Keyword.fetch!(opts, :file)
    file_field = Keyword.get(opts, :file_field, :file) |> to_string()
    params = Keyword.get(opts, :params, %{})
    headers = Keyword.get(opts, :headers, [])

    request = build_request(resource)

    # Add any additional headers (but not content-type, Req handles that)
    request =
      Enum.reduce(headers, request, fn
        {key, value}, req when is_binary(key) and key != "content-type" ->
          Req.Request.put_header(req, key, value)

        {key, value}, req when is_atom(key) and key != :"content-type" ->
          Req.Request.put_header(req, to_string(key), value)

        _, req ->
          req
      end)

    # Build multipart form
    multipart = build_multipart(file_field, file, params)

    result = Req.post(request, url: path, form_multipart: multipart)

    case result do
      {:ok, %Req.Response{} = response} ->
        {:ok,
         %{
           status: response.status,
           headers: response.headers,
           body: normalize_body(response.body)
         }}

      {:error, exception} ->
        {:error, exception}
    end
  end

  defp build_multipart(file_field, file, params) do
    # Add the file
    # Req expects format: {field_name, {content, options}}
    file_part =
      case file do
        path when is_binary(path) ->
          {file_field, {File.read!(path), filename: Path.basename(path)}}

        %{content: content, filename: filename} ->
          {file_field, {content, filename: filename}}

        %{path: path, filename: filename} ->
          {file_field, {File.read!(path), filename: filename}}

        %{path: path} ->
          {file_field, {File.read!(path), filename: Path.basename(path)}}
      end

    # Add additional params as form fields
    param_parts =
      Enum.map(params, fn {key, value} ->
        {to_string(key), to_string(value)}
      end)

    [file_part | param_parts]
  end
end
