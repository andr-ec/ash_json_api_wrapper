# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.Paginator.Cursor do
  @moduledoc """
  Cursor-based paginator for APIs that use before/after cursor pagination.

  This paginator supports the common cursor-based pagination pattern used by APIs
  like Letta, which use `before`, `after`, `limit`, `order`, and `order_by` parameters.

  ## Options

    * `:after_param` - The query parameter name for the "after" cursor (default: "after")
    * `:before_param` - The query parameter name for the "before" cursor (default: "before")
    * `:limit_param` - The query parameter name for the limit (default: "limit")
    * `:order_param` - The query parameter name for sort order (default: "order")
    * `:order_by_param` - The query parameter name for sort field (default: "order_by")
    * `:limit` - Default page size (default: 50)
    * `:order` - Default sort order, "asc" or "desc" (default: "desc")
    * `:order_by` - Default field to sort by (default: "created_at")
    * `:cursor_path` - JSONPath to extract the next cursor from response (e.g., "$.meta.next_cursor")
    * `:cursor_field` - Field name in entities to use as cursor (e.g., "id")
    * `:has_more_path` - JSONPath to check if more pages exist (e.g., "$.meta.has_more")

  ## Example

      paginator cursor(
        after_param: "after",
        limit_param: "limit",
        limit: 100,
        cursor_field: "id"
      )
  """

  use AshJsonApiWrapper.Paginator

  @impl true
  def start(opts) do
    params = %{}

    # Add limit
    limit_param = Keyword.get(opts, :limit_param, "limit")
    limit = Keyword.get(opts, :limit, 50)
    params = Map.put(params, limit_param, limit)

    # Add order if configured
    params =
      if order_param = Keyword.get(opts, :order_param) do
        order = Keyword.get(opts, :order, "desc")
        Map.put(params, order_param, order)
      else
        params
      end

    # Add order_by if configured
    params =
      if order_by_param = Keyword.get(opts, :order_by_param) do
        order_by = Keyword.get(opts, :order_by, "created_at")
        Map.put(params, order_by_param, order_by)
      else
        params
      end

    {:ok, %{params: params}}
  end

  @impl true
  def continue(response, entities, opts) do
    limit = Keyword.get(opts, :limit, 50)

    # Check if we should continue
    should_continue? = should_continue?(response, entities, limit, opts)

    if should_continue? do
      case get_next_cursor(response, entities, opts) do
        {:ok, cursor} when not is_nil(cursor) ->
          after_param = Keyword.get(opts, :after_param, "after")
          limit_param = Keyword.get(opts, :limit_param, "limit")

          params = %{after_param => cursor, limit_param => limit}

          # Include order params if configured
          params =
            if order_param = Keyword.get(opts, :order_param) do
              order = Keyword.get(opts, :order, "desc")
              Map.put(params, order_param, order)
            else
              params
            end

          params =
            if order_by_param = Keyword.get(opts, :order_by_param) do
              order_by = Keyword.get(opts, :order_by, "created_at")
              Map.put(params, order_by_param, order_by)
            else
              params
            end

          {:ok, %{params: params}}

        _ ->
          :halt
      end
    else
      :halt
    end
  end

  defp should_continue?(response, entities, limit, opts) do
    cond do
      # If has_more_path is configured, use it
      has_more_path = Keyword.get(opts, :has_more_path) ->
        case ExJSONPath.eval(response, has_more_path) do
          {:ok, [true | _]} -> true
          _ -> false
        end

      # Otherwise, check if we received a full page
      true ->
        length(entities) >= limit
    end
  end

  defp get_next_cursor(response, entities, opts) do
    cond do
      # If cursor_path is configured, extract from response metadata
      cursor_path = Keyword.get(opts, :cursor_path) ->
        case ExJSONPath.eval(response, cursor_path) do
          {:ok, [cursor | _]} when not is_nil(cursor) -> {:ok, cursor}
          _ -> {:ok, nil}
        end

      # If cursor_field is configured, use last entity's field value
      cursor_field = Keyword.get(opts, :cursor_field) ->
        case List.last(entities) do
          nil ->
            {:ok, nil}

          last_entity ->
            cursor =
              cond do
                is_map(last_entity) -> Map.get(last_entity, cursor_field) || Map.get(last_entity, to_string(cursor_field))
                is_struct(last_entity) -> Map.get(last_entity, String.to_existing_atom(cursor_field))
                true -> nil
              end

            {:ok, cursor}
        end

      # Default: use "id" field from last entity
      true ->
        case List.last(entities) do
          nil -> {:ok, nil}
          last_entity -> {:ok, Map.get(last_entity, "id") || Map.get(last_entity, :id)}
        end
    end
  end
end
