# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.DataLayer.Transformers.SetActionRun do
  @moduledoc """
  Automatically sets `run AshJsonApiWrapper.Action` for generic actions that have
  a matching endpoint configuration (action_endpoint, stream_endpoint, upload_endpoint,
  or async_endpoint) and no `run` already specified.
  """
  use Spark.Dsl.Transformer

  alias Spark.Dsl.Transformer

  # Run after Ash's transformers have processed actions
  @impl true
  def after?(Ash.Resource.Transformers.SetPrimaryActions), do: true
  def after?(_), do: false

  @impl Spark.Dsl.Transformer
  def transform(dsl) do
    # Get all endpoint names that support generic actions
    endpoint_action_names = get_endpoint_action_names(dsl)

    # Get all generic actions
    actions = Transformer.get_entities(dsl, [:actions])

    # Find generic actions without a run that have a matching endpoint
    actions
    |> Enum.filter(fn action ->
      action.type == :action &&
        is_nil(action.run) &&
        action.name in endpoint_action_names
    end)
    |> Enum.reduce({:ok, dsl}, fn action, {:ok, dsl} ->
      updated_action = %{action | run: {AshJsonApiWrapper.Action, []}}

      matcher = fn record ->
        record.__struct__ == updated_action.__struct__ && record.name == updated_action.name
      end

      {:ok, Transformer.replace_entity(dsl, [:actions], updated_action, matcher)}
    end)
  end

  defp get_endpoint_action_names(dsl) do
    dsl
    |> AshJsonApiWrapper.DataLayer.Info.endpoints()
    |> Enum.flat_map(fn
      %AshJsonApiWrapper.ActionEndpoint{action: action} -> [action]
      %AshJsonApiWrapper.StreamEndpoint{action: action} -> [action]
      %AshJsonApiWrapper.UploadEndpoint{action: action} -> [action]
      %AshJsonApiWrapper.AsyncEndpoint{action: action} -> [action]
      _ -> []
    end)
  end
end
