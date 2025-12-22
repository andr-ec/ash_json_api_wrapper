# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.StreamEndpoint do
  @moduledoc """
  Represents a streaming endpoint configuration for Server-Sent Events (SSE).

  Stream endpoints are used for real-time streaming responses like:
  - Message streaming from AI agents
  - Live event feeds
  - Chat completions with streaming
  """

  defstruct [
    :action,
    :path,
    :method,
    :event_type,
    :write_entity_path,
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
      The path for this streaming endpoint. Supports path parameters.
      E.g., `/agents/:agent_id/messages/stream`
      """
    ],
    method: [
      type: {:in, [:get, :post]},
      default: :post,
      doc: "The HTTP method to use (typically POST for message streaming)"
    ],
    event_type: [
      type: {:in, [:sse, :ndjson]},
      default: :sse,
      doc: """
      The streaming format:
      - `:sse` - Server-Sent Events format (data: prefixed lines)
      - `:ndjson` - Newline-delimited JSON
      """
    ]
  ]

  def schema, do: @schema
end
