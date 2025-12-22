# SPDX-FileCopyrightText: 2021 ash_json_api_wrapper contributors <https://github.com/ash-project/ash_json_api_wrapper/graphs.contributors>
#
# SPDX-License-Identifier: MIT

defmodule AshJsonApiWrapper.OpenApi.CybridTest do
  use ExUnit.Case
  require Ash.Query
  @moduletag :oapi_cybrid

  @json "test/support/cybrid.json" |> File.read!() |> Jason.decode!()

  @config [
    base_url: "https://bank.sandbox.cybrid.app",
    auth: {:bearer, "test_token"},
    resources: [
      "Cybrid.Account": [
        path: "/api/accounts",
        object_type: "components.schemas.Account",
        primary_key: "guid",
        entity_path: "objects",
        fields: [
          guid: [
            filter_handler: {:place_in_csv_list, ["guid"]}
          ],
          bank_guid: [
            filter_handler: {:place_in_csv_list, ["bank_guid"]}
          ],
          customer_guid: [
            filter_handler: {:place_in_csv_list, ["customer_guid"]}
          ]
        ]
      ]
    ]
  ]

  defmodule Domain do
    use Ash.Domain,
      validate_config_inclusion?: false

    resources do
      allow_unregistered? true
    end
  end

  test "it does stuff" do
    @json
    |> AshJsonApiWrapper.OpenApi.ResourceGenerator.generate(Domain, @config)
    |> Enum.map(fn {resource, code} ->
      Code.eval_string(code)
      resource
    end)
  end
end
