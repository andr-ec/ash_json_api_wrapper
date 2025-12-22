# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.ErrorParser do
  @moduledoc """
  Parses error responses from wrapped APIs into structured Ash errors.

  This module provides utilities to convert HTTP error responses into
  appropriate Ash error types based on status codes and response bodies.

  ## Supported Error Formats

  The parser handles common API error formats:

  1. Simple detail format:
     ```json
     {"detail": "Error message"}
     ```

  2. FastAPI/Pydantic validation format:
     ```json
     {
       "detail": [
         {"loc": ["body", "name"], "msg": "field required", "type": "value_error.missing"}
       ]
     }
     ```

  3. Standard validation format:
     ```json
     {
       "errors": [
         {"field": "email", "message": "is invalid"}
       ]
     }
     ```

  ## Usage

  ```elixir
  case AshJsonApiWrapper.Http.request(resource, opts) do
    {:ok, %{status: status} = response} when status >= 400 ->
      {:error, AshJsonApiWrapper.ErrorParser.parse(response)}

    {:ok, response} ->
      {:ok, response}
  end
  ```
  """

  alias AshJsonApiWrapper.Errors

  @doc """
  Parses an HTTP response into an appropriate error struct.

  Returns an error struct based on the status code and response body.
  """
  def parse(%{status: status, body: body, headers: headers}) do
    parsed_body = parse_body(body)
    retry_after = get_retry_after(headers)

    case status do
      401 ->
        Errors.Unauthorized.exception(
          status: status,
          detail: get_detail(parsed_body)
        )

      403 ->
        Errors.Forbidden.exception(
          status: status,
          detail: get_detail(parsed_body)
        )

      404 ->
        Errors.NotFound.exception(
          status: status,
          detail: get_detail(parsed_body)
        )

      409 ->
        Errors.Conflict.exception(
          status: status,
          detail: get_detail(parsed_body)
        )

      422 ->
        Errors.Validation.exception(
          status: status,
          errors: get_validation_errors(parsed_body),
          detail: get_detail(parsed_body)
        )

      429 ->
        Errors.RateLimited.exception(
          status: status,
          detail: get_detail(parsed_body),
          retry_after: retry_after
        )

      status when status >= 500 ->
        Errors.ServerError.exception(
          status: status,
          detail: get_detail(parsed_body)
        )

      _ ->
        Errors.ApiError.exception(
          status: status,
          detail: get_detail(parsed_body),
          body: parsed_body
        )
    end
  end

  def parse(%{status: _status} = response) do
    parse(Map.put(response, :body, nil))
  end

  @doc """
  Parses an HTTP response and returns it as a string error message.

  Useful for backward compatibility with code expecting string errors.
  """
  def parse_to_string(%{status: status, body: body} = _response) do
    parsed_body = parse_body(body)
    detail = get_detail(parsed_body)

    if detail do
      "HTTP #{status}: #{detail}"
    else
      "HTTP #{status} error"
    end
  end

  # Parse body to map if it's JSON
  defp parse_body(nil), do: nil
  defp parse_body(""), do: nil
  defp parse_body(body) when is_map(body), do: body
  defp parse_body(body) when is_list(body), do: %{"errors" => body}

  defp parse_body(body) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, parsed} -> parsed
      {:error, _} -> %{"detail" => body}
    end
  end

  # Extract detail message from various formats
  defp get_detail(nil), do: nil

  defp get_detail(%{"detail" => detail}) when is_binary(detail), do: detail

  defp get_detail(%{"detail" => details}) when is_list(details) do
    # FastAPI validation format - convert to string
    details
    |> Enum.map(&format_validation_error/1)
    |> Enum.join("; ")
  end

  defp get_detail(%{"error" => error}) when is_binary(error), do: error
  defp get_detail(%{"message" => message}) when is_binary(message), do: message
  defp get_detail(%{"error" => %{"message" => message}}), do: message
  defp get_detail(_), do: nil

  # Extract validation errors
  defp get_validation_errors(nil), do: []

  defp get_validation_errors(%{"detail" => details}) when is_list(details) do
    details
  end

  defp get_validation_errors(%{"errors" => errors}) when is_list(errors) do
    errors
  end

  defp get_validation_errors(_), do: []

  # Format individual validation error
  defp format_validation_error(%{"loc" => loc, "msg" => msg}) do
    field = Enum.join(loc, ".")
    "#{field}: #{msg}"
  end

  defp format_validation_error(%{"field" => field, "message" => msg}) do
    "#{field}: #{msg}"
  end

  defp format_validation_error(error) when is_binary(error), do: error
  defp format_validation_error(error), do: inspect(error)

  # Get retry-after header value
  defp get_retry_after(headers) when is_map(headers) do
    case Map.get(headers, "retry-after") || Map.get(headers, "Retry-After") do
      [value | _] -> parse_retry_after(value)
      value when is_binary(value) -> parse_retry_after(value)
      _ -> nil
    end
  end

  defp get_retry_after(headers) when is_list(headers) do
    headers
    |> Enum.find(fn {key, _} ->
      String.downcase(to_string(key)) == "retry-after"
    end)
    |> case do
      {_, value} -> parse_retry_after(value)
      nil -> nil
    end
  end

  defp get_retry_after(_), do: nil

  defp parse_retry_after(value) when is_binary(value) do
    case Integer.parse(value) do
      {seconds, ""} -> seconds
      _ -> nil
    end
  end

  defp parse_retry_after(_), do: nil
end
