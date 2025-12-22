# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.CustomPagination.Test do
  use ExUnit.Case
  require Ash.Query
  @moduletag :custom_pagination

  # ── Custom paginator ──

  defmodule CustomPaginator do
    use AshJsonApiWrapper.Paginator

    defp cursor do
      case :ets.whereis(:cursor) do
        :undefined ->
          :ets.new(:cursor, [:set, :protected, :named_table])
          |> :ets.insert({self(), 1})

          1

        _ ->
          [{_, value} | _rest] = :ets.lookup(:cursor, self())
          value
      end
    end

    defp increment_cursor do
      :ets.insert(:cursor, {self(), cursor() + 1})
    end

    defp reset_cursor do
      cursor()
      :ets.insert(:cursor, {self(), 1})
    end

    def start(_opts) do
      reset_cursor()
      {:ok, %{params: %{"p" => 1}}}
    end

    def continue(_response, [], _) do
      :halt
    end

    def continue(_response, _entities, _opts) do
      increment_cursor()
      {:ok, %{params: %{"p" => cursor()}}}
    end
  end

  # ── Resource ──

  defmodule Users do
    use Ash.Resource,
      domain: AshJsonApiWrapper.CustomPagination.Test.Domain,
      data_layer: AshJsonApiWrapper.DataLayer,
      validate_domain_inclusion?: false

    json_api_wrapper do
      base_url("https://65383945a543859d1bb1528e.mockapi.io/api/v1")

      req(fn ->
        Req.new()
        |> Req.Request.register_options([:plug])
        |> Req.Request.merge_options(plug: {Req.Test, AshJsonApiWrapper.CustomPagination.Test.Users})
      end)

      endpoints do
        endpoint :list_users do
          path("/users")
          limit_with {:param, "l"}
          runtime_sort? true
          paginator CustomPaginator
        end
      end
    end

    actions do
      read(:list_users) do
        primary?(true)

        pagination do
          offset?(true)
          required?(true)
          default_limit(50)
        end
      end
    end

    attributes do
      attribute :id, :integer do
        primary_key?(true)
        allow_nil?(false)
      end

      attribute(:name, :string)
    end
  end

  defmodule Domain do
    use Ash.Domain, validate_config_inclusion?: false

    resources do
      allow_unregistered?(true)
    end
  end

  # ── Test it! ──

  test "it works" do
    Application.put_env(:ash, :validate_api_resource_inclusion?, false)
    Application.put_env(:ash, :validate_api_config_inclusion?, false)

    Req.Test.stub(AshJsonApiWrapper.CustomPagination.Test.Users, fn conn ->
      query = Plug.Conn.fetch_query_params(conn).query_params

      case query do
        %{"l" => "3", "p" => "2"} ->
          Req.Test.json(conn, [])

        %{"l" => "3", "p" => "1"} ->
          Req.Test.json(conn, [
            %{"name" => "Kendra Ernser", "id" => "1"},
            %{"name" => "Max Hartman", "id" => "2"},
            %{"name" => "John Benton", "id" => "3"}
          ])

        _ ->
          conn
          |> Plug.Conn.put_status(500)
          |> Plug.Conn.send_resp(500, "Unexpected parameters: #{inspect(query)}")
      end
    end)

    users =
      Users
      |> Ash.Query.for_read(:list_users)
      |> Ash.read!(page: [limit: 2, offset: 0])

    users2 =
      Users
      |> Ash.Query.for_read(:list_users)
      |> Ash.read!(page: [limit: 2, offset: 1])

    users_count = users.results |> Enum.count()
    users2_count = users2.results |> Enum.count()

    assert(users_count == users2_count)
  end
end
