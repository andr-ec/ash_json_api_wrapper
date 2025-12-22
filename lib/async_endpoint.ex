# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.AsyncEndpoint do
  @moduledoc """
  Represents an async endpoint configuration for background operations.

  Async endpoints are used for operations that return a job ID and require
  polling to get the final result.

  ## Example

      async_endpoint :send_message_async do
        path "/agents/:agent_id/messages/async"
        method :post
        job_id_path "$.run_id"
        poll_path "/runs/:job_id"
        poll_interval 1000
        max_poll_attempts 60
        completed_states ["completed", "succeeded"]
        failed_states ["failed", "error", "cancelled"]
        status_path "$.status"
        result_path "$.result"
      end

  ## Options

    * `:action` - The action name this endpoint is for
    * `:path` - The API path for initiating the async operation
    * `:method` - HTTP method (:post, :put, etc.)
    * `:job_id_path` - JSONPath to extract the job/run ID from initial response
    * `:poll_path` - Path template for polling (use :job_id for the ID)
    * `:poll_interval` - Milliseconds between poll attempts (default: 1000)
    * `:max_poll_attempts` - Maximum number of poll attempts (default: 60)
    * `:completed_states` - List of status values indicating completion
    * `:failed_states` - List of status values indicating failure
    * `:status_path` - JSONPath to extract status from poll response
    * `:result_path` - JSONPath to extract final result from poll response
    * `:fields` - Field mappings for the request body
    * `:write_entity_path` - Path in request body to put entity data
  """

  defstruct [
    :action,
    :path,
    :method,
    :job_id_path,
    :poll_path,
    :poll_interval,
    :max_poll_attempts,
    :completed_states,
    :failed_states,
    :status_path,
    :result_path,
    :write_entity_path,
    :entity_path,
    fields: nil,
    __spark_metadata__: nil
  ]

  def schema do
    [
      action: [
        type: :atom,
        required: true,
        doc: "The action this endpoint is for"
      ],
      path: [
        type: :string,
        required: true,
        doc: "The API path for initiating the async operation. Supports :param substitution."
      ],
      method: [
        type: {:one_of, [:post, :put, :patch]},
        default: :post,
        doc: "The HTTP method to use for initiating the operation"
      ],
      job_id_path: [
        type: :string,
        required: true,
        doc: "JSONPath to extract the job/run ID from the initial response (e.g., \"$.run_id\")"
      ],
      poll_path: [
        type: :string,
        required: true,
        doc: "Path template for polling status. Use :job_id for the ID (e.g., \"/runs/:job_id\")"
      ],
      poll_interval: [
        type: :pos_integer,
        default: 1000,
        doc: "Milliseconds between poll attempts"
      ],
      max_poll_attempts: [
        type: :pos_integer,
        default: 60,
        doc: "Maximum number of poll attempts before timing out"
      ],
      completed_states: [
        type: {:list, :string},
        default: ["completed"],
        doc: "List of status values indicating successful completion"
      ],
      failed_states: [
        type: {:list, :string},
        default: ["failed", "cancelled"],
        doc: "List of status values indicating failure"
      ],
      status_path: [
        type: :string,
        default: "$.status",
        doc: "JSONPath to extract status from poll response"
      ],
      result_path: [
        type: :string,
        doc: "JSONPath to extract final result from poll response. If not set, uses full response."
      ],
      entity_path: [
        type: :string,
        doc: "JSONPath to entities in the final result for processing"
      ],
      write_entity_path: [
        type: {:list, :string},
        doc: "Path in request body to put entity data"
      ]
    ]
  end
end
