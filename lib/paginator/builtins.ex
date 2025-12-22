# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.Paginator.Builtins do
  @moduledoc "Builtin paginators"

  @spec continuation_property(String.t(), opts :: Keyword.t()) ::
          AshJsonApiWrapper.Paginator.ref()
  def continuation_property(get, opts) do
    {AshJsonApiWrapper.Paginator.ContinuationProperty, Keyword.put(opts, :get, get)}
  end

  @doc """
  Cursor-based pagination using before/after parameters.

  ## Options

    * `:after_param` - Query parameter for "after" cursor (default: "after")
    * `:before_param` - Query parameter for "before" cursor (default: "before")
    * `:limit_param` - Query parameter for limit (default: "limit")
    * `:order_param` - Query parameter for sort order (optional)
    * `:order_by_param` - Query parameter for sort field (optional)
    * `:limit` - Default page size (default: 50)
    * `:order` - Default sort order "asc" or "desc" (default: "desc")
    * `:order_by` - Default field to sort by (default: "created_at")
    * `:cursor_path` - JSONPath to extract cursor from response
    * `:cursor_field` - Field in entities to use as cursor (default: "id")
    * `:has_more_path` - JSONPath to check for more pages

  ## Examples

      # Simple cursor pagination
      paginator cursor(limit: 100, cursor_field: "id")

      # With order parameters
      paginator cursor(
        limit: 50,
        cursor_field: "id",
        order_param: "order",
        order_by_param: "order_by"
      )

      # With has_more indicator
      paginator cursor(
        limit: 100,
        has_more_path: "$.meta.has_more",
        cursor_path: "$.meta.next_cursor"
      )
  """
  @spec cursor(opts :: Keyword.t()) :: AshJsonApiWrapper.Paginator.ref()
  def cursor(opts \\ []) do
    {AshJsonApiWrapper.Paginator.Cursor, opts}
  end
end
