# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.Errors.ApiError do
  @moduledoc """
  Represents an error response from a wrapped API.

  This error is used for general API errors that don't fall into more specific categories.
  """

  use Splode.Error, fields: [:status, :detail, :body, :request_path], class: :unknown

  def message(%{status: status, detail: detail, request_path: request_path}) do
    path_str = if request_path, do: " at #{request_path}", else: ""
    detail_str = if detail, do: ": #{detail}", else: ""
    "API error#{path_str} (HTTP #{status})#{detail_str}"
  end
end

defmodule AshJsonApiWrapper.Errors.NotFound do
  @moduledoc """
  Represents a 404 Not Found error from a wrapped API.
  """

  use Splode.Error, fields: [:status, :detail, :resource_type, :id], class: :invalid

  def message(%{detail: detail, resource_type: resource_type, id: id}) do
    cond do
      resource_type && id ->
        "#{resource_type} with id #{id} not found"

      detail ->
        detail

      true ->
        "Resource not found"
    end
  end
end

defmodule AshJsonApiWrapper.Errors.Validation do
  @moduledoc """
  Represents a validation error response from a wrapped API.

  This maps to HTTP 422 responses with structured validation errors.
  """

  use Splode.Error, fields: [:status, :errors, :detail], class: :invalid

  def message(%{errors: errors}) when is_list(errors) and length(errors) > 0 do
    errors
    |> Enum.map(&format_validation_error/1)
    |> Enum.join("; ")
  end

  def message(%{detail: detail}) when is_binary(detail), do: detail
  def message(_), do: "Validation failed"

  defp format_validation_error(%{"loc" => loc, "msg" => msg}) do
    field = Enum.join(loc, ".")
    "#{field}: #{msg}"
  end

  defp format_validation_error(%{loc: loc, msg: msg}) do
    field = Enum.join(loc, ".")
    "#{field}: #{msg}"
  end

  defp format_validation_error(%{"field" => field, "message" => msg}) do
    "#{field}: #{msg}"
  end

  defp format_validation_error(%{field: field, message: msg}) do
    "#{field}: #{msg}"
  end

  defp format_validation_error(error) when is_binary(error), do: error
  defp format_validation_error(error), do: inspect(error)
end

defmodule AshJsonApiWrapper.Errors.Unauthorized do
  @moduledoc """
  Represents a 401 Unauthorized error from a wrapped API.
  """

  use Splode.Error, fields: [:status, :detail], class: :forbidden

  def message(%{detail: detail}) when is_binary(detail), do: detail
  def message(_), do: "Unauthorized"
end

defmodule AshJsonApiWrapper.Errors.Forbidden do
  @moduledoc """
  Represents a 403 Forbidden error from a wrapped API.
  """

  use Splode.Error, fields: [:status, :detail], class: :forbidden

  def message(%{detail: detail}) when is_binary(detail), do: detail
  def message(_), do: "Forbidden"
end

defmodule AshJsonApiWrapper.Errors.Conflict do
  @moduledoc """
  Represents a 409 Conflict error from a wrapped API.

  This typically occurs during upsert operations when there's a conflict.
  """

  use Splode.Error, fields: [:status, :detail], class: :invalid

  def message(%{detail: detail}) when is_binary(detail), do: detail
  def message(_), do: "Conflict"
end

defmodule AshJsonApiWrapper.Errors.RateLimited do
  @moduledoc """
  Represents a 429 Too Many Requests error from a wrapped API.
  """

  use Splode.Error, fields: [:status, :detail, :retry_after], class: :unknown

  def message(%{detail: detail, retry_after: retry_after}) do
    base = detail || "Rate limited"
    if retry_after, do: "#{base} (retry after #{retry_after}s)", else: base
  end
end

defmodule AshJsonApiWrapper.Errors.ServerError do
  @moduledoc """
  Represents a 5xx server error from a wrapped API.
  """

  use Splode.Error, fields: [:status, :detail], class: :framework

  def message(%{status: status, detail: detail}) do
    detail_str = if detail, do: ": #{detail}", else: ""
    "Server error (HTTP #{status})#{detail_str}"
  end
end
