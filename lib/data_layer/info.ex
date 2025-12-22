# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.DataLayer.Info do
  @moduledoc "Introspection helpers for AshJsonApiWrapper.DataLayer"

  alias Spark.Dsl.Extension

  @spec endpoint_base(map | Ash.Resource.t()) :: String.t() | nil
  def endpoint_base(resource) do
    Extension.get_opt(resource, [:json_api_wrapper, :endpoints], :base, nil, false)
  end

  @spec req(map | Ash.Resource.t()) :: (-> Req.Request.t()) | module | nil
  def req(resource) do
    Extension.get_opt(
      resource,
      [:json_api_wrapper],
      :req,
      nil,
      false
    )
  end

  @spec base_url(map | Ash.Resource.t()) :: String.t() | nil
  def base_url(resource) do
    Extension.get_opt(
      resource,
      [:json_api_wrapper],
      :base_url,
      nil,
      false
    )
  end

  @spec auth(map | Ash.Resource.t()) :: term | nil
  def auth(resource) do
    Extension.get_opt(
      resource,
      [:json_api_wrapper],
      :auth,
      nil,
      false
    )
  end

  @spec base_entity_path(map | Ash.Resource.t()) :: String.t() | nil
  def base_entity_path(resource) do
    Extension.get_opt(resource, [:json_api_wrapper], :base_entity_path, nil, false)
  end

  @spec base_paginator(map | Ash.Resource.t()) :: AshJsonApiWrapper.Paginator.ref()
  def base_paginator(resource) do
    Extension.get_opt(resource, [:json_api_wrapper], :base_paginator, nil, false)
  end

  @spec field(map | Ash.Resource.t(), atom) :: AshJsonApiWrapper.Field.t() | nil
  def field(resource, name) do
    resource
    |> fields()
    |> Enum.find(&(&1.name == name))
  end

  @spec fields(map | Ash.Resource.t()) :: list(AshJsonApiWrapper.Field.t())
  def fields(resource) do
    Extension.get_entities(resource, [:json_api_wrapper, :fields])
  end

  @spec endpoint(map | Ash.Resource.t(), atom) :: AshJsonApiWrapper.Endpoint.t() | nil
  def endpoint(resource, action) do
    default_endpoint = AshJsonApiWrapper.Endpoint.default(resource)

    resource
    |> Extension.get_entities([:json_api_wrapper, :endpoints])
    # Only consider standard Endpoint types (not ActionEndpoint, UploadEndpoint, etc.)
    |> Enum.filter(&match?(%AshJsonApiWrapper.Endpoint{}, &1))
    |> Enum.reject(& &1.get_for)
    |> Enum.find(&Enum.member?(&1.action, action))
    |> case do
      nil ->
        default_endpoint

      endpoint ->
        if default_endpoint.path && endpoint.path do
          %{endpoint | path: default_endpoint.path <> endpoint.path}
        else
          %{endpoint | path: endpoint.path || default_endpoint.path}
        end
    end
  end

  @spec get_endpoint(map | Ash.Resource.t(), atom, atom) :: AshJsonApiWrapper.Endpoint.t() | nil
  def get_endpoint(resource, action, get_for) do
    default_endpoint = AshJsonApiWrapper.Endpoint.default(resource)

    resource
    |> Extension.get_entities([:json_api_wrapper, :endpoints])
    # Only consider standard Endpoint types (not ActionEndpoint, UploadEndpoint, etc.)
    |> Enum.filter(&match?(%AshJsonApiWrapper.Endpoint{}, &1))
    |> Enum.find(fn endpoint ->
      Enum.member?(endpoint.action, action) && endpoint.get_for == get_for
    end)
    |> case do
      nil ->
        nil

      endpoint ->
        if default_endpoint.path && endpoint.path do
          %{endpoint | path: default_endpoint.path <> endpoint.path}
        else
          %{endpoint | path: endpoint.path || default_endpoint.path}
        end
    end
  end

  @spec endpoints(map | Ash.Resource.t()) :: list(AshJsonApiWrapper.Endpoint.t())
  def endpoints(resource) do
    Extension.get_entities(resource, [:json_api_wrapper, :endpoints])
  end

  @spec action_endpoint(map | Ash.Resource.t(), atom) :: AshJsonApiWrapper.ActionEndpoint.t() | nil
  def action_endpoint(resource, action) do
    base_path = endpoint_base(resource)

    resource
    |> Extension.get_entities([:json_api_wrapper, :endpoints])
    |> Enum.find(fn
      %AshJsonApiWrapper.ActionEndpoint{action: a} -> a == action
      _ -> false
    end)
    |> case do
      nil ->
        nil

      endpoint ->
        if base_path && endpoint.path do
          %{endpoint | path: base_path <> endpoint.path}
        else
          endpoint
        end
    end
  end

  @spec stream_endpoint(map | Ash.Resource.t(), atom) :: AshJsonApiWrapper.StreamEndpoint.t() | nil
  def stream_endpoint(resource, action) do
    base_path = endpoint_base(resource)

    resource
    |> Extension.get_entities([:json_api_wrapper, :endpoints])
    |> Enum.find(fn
      %AshJsonApiWrapper.StreamEndpoint{action: a} -> a == action
      _ -> false
    end)
    |> case do
      nil ->
        nil

      endpoint ->
        if base_path && endpoint.path do
          %{endpoint | path: base_path <> endpoint.path}
        else
          endpoint
        end
    end
  end

  @spec upload_endpoint(map | Ash.Resource.t(), atom) :: AshJsonApiWrapper.UploadEndpoint.t() | nil
  def upload_endpoint(resource, action) do
    base_path = endpoint_base(resource)

    resource
    |> Extension.get_entities([:json_api_wrapper, :endpoints])
    |> Enum.find(fn
      %AshJsonApiWrapper.UploadEndpoint{action: a} -> a == action
      _ -> false
    end)
    |> case do
      nil ->
        nil

      endpoint ->
        if base_path && endpoint.path do
          %{endpoint | path: base_path <> endpoint.path}
        else
          endpoint
        end
    end
  end

  @spec async_endpoint(map | Ash.Resource.t(), atom) :: AshJsonApiWrapper.AsyncEndpoint.t() | nil
  def async_endpoint(resource, action) do
    base_path = endpoint_base(resource)

    resource
    |> Extension.get_entities([:json_api_wrapper, :endpoints])
    |> Enum.find(fn
      %AshJsonApiWrapper.AsyncEndpoint{action: a} -> a == action
      _ -> false
    end)
    |> case do
      nil ->
        nil

      endpoint ->
        if base_path && endpoint.path do
          %{endpoint | path: base_path <> endpoint.path}
        else
          endpoint
        end
    end
  end
end
