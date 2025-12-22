# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.Action do
  @moduledoc """
  A generic action implementation for AshJsonApiWrapper.

  Use this module as the `run` implementation for generic actions that have
  a corresponding `action_endpoint`, `stream_endpoint`, `upload_endpoint`,
  or `async_endpoint` configured in the resource's `json_api_wrapper` DSL.

  ## Example

      action_endpoint :attach_source do
        path "/:agent_id/folders/attach/:source_id"
        method :patch
      end

      action :attach_source, :map do
        argument :agent_id, :string, allow_nil?: false
        argument :source_id, :string, allow_nil?: false

        run AshJsonApiWrapper.Action
      end

  This eliminates the need to create a separate module for each generic action.
  """
  use Ash.Resource.Actions.Implementation

  @impl true
  def run(input, _opts, _context) do
    AshJsonApiWrapper.DataLayer.run_action(input.resource, input.action, input)
  end
end
