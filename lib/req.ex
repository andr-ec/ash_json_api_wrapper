# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.Req do
  @moduledoc """
  Builds Req request pipelines for JSON API wrapper resources.

  This module provides a modern HTTP client implementation using Req,
  supporting pluggable authentication, error handling, and streaming.

  ## Usage

  You can configure Req in your resource DSL:

      json_api_wrapper do
        # Option 1: Simple configuration
        base_url "https://api.example.com"
        auth {:bearer, {MyApp.Config, :api_token, []}}

        # Option 2: Custom Req builder function
        req fn ->
          Req.new()
          |> AshJsonApiWrapper.Req.attach(
            base_url: "https://api.example.com",
            auth: {:bearer, System.get_env("API_TOKEN")}
          )
        end
      end
  """

  @doc """
  Creates a new Req request with default configuration.
  """
  def new(opts \\ []) do
    Req.new(opts)
  end

  @doc """
  Attaches the JSON API wrapper plugin to a request.

  ## Options

    * `:base_url` - The base URL for all requests
    * `:auth` - Authentication configuration (see below)
    * `:headers` - Additional headers to include
    * `:timeout` - Request timeout in milliseconds (default: 30_000)

  ## Authentication Options

    * `{:bearer, token}` - Bearer token authentication
    * `{:bearer, {module, function, args}}` - Dynamic token via MFA
    * `{:basic, "user:pass"}` - Basic authentication
    * `{:api_key, header: "X-API-Key", value: "key"}` - API key header

  """
  def attach(%Req.Request{} = request, opts \\ []) do
    # Set base_url directly so Req's built-in put_base_url step can use it
    base_opts =
      if opts[:base_url] do
        [base_url: opts[:base_url]]
      else
        []
      end

    request
    |> Req.Request.register_options([:json_api_wrapper_auth])
    |> Req.Request.merge_options([json_api_wrapper_auth: opts[:auth]] ++ base_opts)
    |> Req.Request.append_request_steps(
      json_api_wrapper_auth: &apply_auth/1,
      json_api_wrapper_headers: &apply_default_headers/1
    )
  end

  @doc """
  Makes a GET request using the configured Req client.
  """
  def get(request, url, opts \\ []) do
    request
    |> Req.get(url: url, params: opts[:params])
    |> handle_response()
  end

  @doc """
  Makes a POST request using the configured Req client.
  """
  def post(request, url, opts \\ []) do
    request
    |> Req.post(url: url, json: opts[:json], params: opts[:params])
    |> handle_response()
  end

  @doc """
  Makes a PATCH request using the configured Req client.
  """
  def patch(request, url, opts \\ []) do
    request
    |> Req.patch(url: url, json: opts[:json], params: opts[:params])
    |> handle_response()
  end

  @doc """
  Makes a PUT request using the configured Req client.
  """
  def put(request, url, opts \\ []) do
    request
    |> Req.put(url: url, json: opts[:json], params: opts[:params])
    |> handle_response()
  end

  @doc """
  Makes a DELETE request using the configured Req client.
  """
  def delete(request, url, opts \\ []) do
    request
    |> Req.delete(url: url, params: opts[:params])
    |> handle_response()
  end

  # Request steps
  defp apply_auth(request) do
    case request.options[:json_api_wrapper_auth] do
      {:bearer, token} when is_binary(token) ->
        Req.Request.put_header(request, "authorization", "Bearer #{token}")

      {:bearer, {mod, fun, args}} ->
        token = apply(mod, fun, args)
        Req.Request.put_header(request, "authorization", "Bearer #{token}")

      {:basic, credentials} when is_binary(credentials) ->
        encoded = Base.encode64(credentials)
        Req.Request.put_header(request, "authorization", "Basic #{encoded}")

      {:api_key, opts} when is_list(opts) ->
        header = Keyword.fetch!(opts, :header)
        value = Keyword.fetch!(opts, :value)
        Req.Request.put_header(request, header, value)

      nil ->
        request
    end
  end

  defp apply_default_headers(request) do
    request
    |> Req.Request.put_new_header("accept", "application/json")
    |> Req.Request.put_new_header("content-type", "application/json")
  end

  # Response handling - normalize to match Tesla response format for compatibility
  defp handle_response({:ok, %Req.Response{} = response}) do
    {:ok,
     %{
       status: response.status,
       headers: response.headers,
       body: encode_body(response.body)
     }}
  end

  defp handle_response({:error, exception}) do
    {:error, exception}
  end

  # Req automatically decodes JSON, but we need it as a string for compatibility
  defp encode_body(body) when is_map(body) or is_list(body) do
    Jason.encode!(body)
  end

  defp encode_body(body), do: body
end
