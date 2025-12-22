# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.ActionEndpoint do
  @moduledoc """
  Represents a custom action endpoint configuration for non-CRUD operations.

  Action endpoints support operations like:
  - Attach/detach operations (e.g., `/agents/:id/tools/attach/:tool_id`)
  - Search endpoints (e.g., `/agents/search`)
  - Run/execute endpoints (e.g., `/agents/:id/tools/:tool_name/run`)
  - Export/import operations
  """

  defstruct [
    :action,
    :path,
    :method,
    :entity_path,
    :write_entity_path,
    :response_type,
    fields: nil,
    __spark_metadata__: nil
  ]

  @schema [
    action: [
      type: :atom,
      required: true,
      doc: "The name of the action this endpoint is for"
    ],
    path: [
      type: :string,
      required: true,
      doc: """
      The path for this endpoint. Supports path parameters from action arguments.
      E.g., `/agents/:agent_id/tools/attach/:tool_id`
      """
    ],
    method: [
      type: {:in, [:get, :post, :patch, :put, :delete]},
      default: :post,
      doc: "The HTTP method to use for this endpoint"
    ],
    entity_path: [
      type: :string,
      doc: "A JSONPath to extract the result entity from the response"
    ],
    write_entity_path: [
      type: {:list, :string},
      doc: "A path to nest the request body under"
    ],
    response_type: [
      type: {:in, [:entity, :map, :none]},
      default: :entity,
      doc: """
      How to handle the response:
      - `:entity` - Parse response as a resource entity
      - `:map` - Return response body as a map
      - `:none` - Ignore response body (for void actions)
      """
    ]
  ]

  def schema, do: @schema
end
