defmodule TransactionalSystemElixirPhoenix.Runtime.ContractTest do
  @moduledoc "The runtime contract (TransactionalSystemElixirPhoenix.Runtime.Contract): field rules, roles and money, without a database."
  use ExUnit.Case, async: true

  alias TransactionalSystemElixirPhoenix.Runtime.CommandService.DomainError
  alias TransactionalSystemElixirPhoenix.Runtime.CommandService.UnknownCommandError
  alias TransactionalSystemElixirPhoenix.Runtime.Contract

  @op %{
    "fields" => [
      %{"name" => "amount", "rules" => ["required", "money", "unsigned"]},
      %{"name" => "currency", "rules" => ["required", "currency"]},
      %{"name" => "email", "rules" => ["email"]},
      %{"name" => "id", "rules" => ["uuid"]},
      %{"name" => "count", "rules" => ["integer", "min 1", "max 10"]},
      %{"name" => "kind", "rules" => ["enum a,b"]},
      %{"name" => "on", "rules" => ["date"]}
    ],
    "roles" => ["teller"],
    "permissions" => ["transfers:write"]
  }

  defp rules_of(payload), do: @op |> Contract.field_errors(payload) |> Enum.map(&"#{&1["field"]}:#{&1["rule"]}") |> Enum.sort()

  test "a valid payload has no errors" do
    assert Contract.field_errors(@op, %{"amount" => "1250.50", "currency" => "USD", "email" => "a@b.co", "id" => "00000000-0000-4000-8000-000000000001",
             "count" => 3, "kind" => "a", "on" => "2026-01-15"}) == []
  end

  test "every broken field is listed" do
    assert rules_of(%{"currency" => "usd", "email" => "x", "id" => "1", "count" => 0, "kind" => "c", "on" => "2026-02-30"}) ==
             ["amount:required", "count:min", "currency:currency", "email:email", "id:uuid", "kind:enum", "on:date"]

    assert rules_of(%{"amount" => "-5.00", "currency" => "USD"}) == ["amount:unsigned"]
    assert rules_of(%{"amount" => "10.5", "currency" => "JPY", "count" => 2.5}) == ["amount:money", "count:integer"]
    assert rules_of(%{"amount" => 10, "currency" => "USD", "count" => true}) == ["amount:money", "count:integer", "count:min"]
    assert [%{"message" => "amount is required"} | _] = Contract.field_errors(@op, %{"currency" => "USD"})
  end

  test "roles and permissions" do
    assert Contract.authorize(@op, %{roles: ["teller"], permissions: ["transfers:write"]}, "T.x") == :ok
    assert_raise Contract.ForbiddenError, ~r/role teller/, fn -> Contract.authorize(@op, %{roles: ["customer"], permissions: ["transfers:write"]}, "T.x") end
    assert_raise Contract.ForbiddenError, ~r/permission transfers:write/, fn -> Contract.authorize(@op, %{roles: ["teller"]}, "T.x") end
  end

  test "check_command knows the commands of the contract" do
    contracts = %{"ContractTest" => %{"commands" => %{"pay" => @op}}}
    assert Contract.check_command("ContractTest", "pay", %{"amount" => "1.00", "currency" => "USD"}, nil, contracts) == :ok
    error = assert_raise Contract.PayloadError, fn -> Contract.check_command("ContractTest", "pay", %{"currency" => "USD"}, nil, contracts) end
    assert error.errors == [%{"field" => "amount", "rule" => "required", "message" => "amount is required"}]
    assert_raise UnknownCommandError, fn -> Contract.check_command("NoSuchAggregate", "x", %{}) end
  end

  test "money is exact with the currency scale" do
    assert Decimal.to_string(Contract.money("1250.5", "USD"), :normal) == "1250.50"
    assert Decimal.to_string(Contract.money("1250", "JPY"), :normal) == "1250"
    assert_raise DomainError, fn -> Contract.money("10.5", "JPY") end
    assert_raise DomainError, fn -> Contract.money("ten", "USD") end
  end
end
