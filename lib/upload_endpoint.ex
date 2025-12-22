# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.UploadEndpoint do
  @moduledoc """
  Represents a file upload endpoint configuration.

  Upload endpoints are used for multipart form data uploads like:
  - Uploading files to folders
  - Uploading documents to sources
  """

  defstruct [
    :action,
    :path,
    :file_field,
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
      The path for this upload endpoint. Supports path parameters.
      E.g., `/folders/:folder_id/upload`
      """
    ],
    file_field: [
      type: :atom,
      default: :file,
      doc: "The name of the form field for the file (default: :file)"
    ],
    entity_path: [
      type: :string,
      doc: "A JSONPath to extract the result entity from the response"
    ],
    write_entity_path: [
      type: {:list, :string},
      doc: "A path to nest additional fields under in the request"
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
