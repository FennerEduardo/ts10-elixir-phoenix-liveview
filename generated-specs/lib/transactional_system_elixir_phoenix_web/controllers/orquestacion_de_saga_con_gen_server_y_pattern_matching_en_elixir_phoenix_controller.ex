defmodule TransactionalSystemElixirPhoenixWeb.OrquestacionDeSagaConGenServerYPatternMatchingEnElixirPhoenixController do
  @moduledoc "POST /api/v1/orquestacion-de-saga-con-gen-server-y-pattern-matching-en-elixir-phoenix/:id/:command (process_orquestacion_de_saga_con_gen_server_y_pattern_matching_en_elixir_phoenix)."
  # ghk:implements OrquestacionDeSagaConGenServerYPatternMatchingEnElixirPhoenix
  use Phoenix.Controller, formats: [:json]

  alias TransactionalSystemElixirPhoenix.Runtime.CommandService.DomainError
  alias TransactionalSystemElixirPhoenix.Runtime.CommandService.UnknownCommandError
  alias TransactionalSystemElixirPhoenix.Runtime.Contract

  @status %{"created" => :accepted, "replayed" => :ok, "in-progress" => :conflict, "key-reused" => :unprocessable_entity}

  def health(conn, _params), do: json(conn, %{status: "ok"})

  def execute(conn, %{"id" => id, "command" => command} = params) do
    authorization = conn |> Plug.Conn.get_req_header("authorization") |> List.first()

    case TransactionalSystemElixirPhoenix.JwtTenant.tenant_from(authorization) do
      nil ->
        conn |> put_status(:unauthorized) |> json(%{detail: "A valid bearer token with a tenant is required"})

      tenant ->
        request = %{
          tenant_id: tenant,
          aggregate_type: "OrquestacionDeSagaConGenServerYPatternMatchingEnElixirPhoenix",
          aggregate_id: id,
          command: command,
          payload: Map.drop(params, ["id", "command"]),
          idempotency_key: conn |> Plug.Conn.get_req_header("idempotency-key") |> List.first(),
          traceparent: conn |> Plug.Conn.get_req_header("traceparent") |> List.first()
        }

        try do
          # The contract of the command (UL-01): it exists (404), the caller may run it (403), the payload meets its rules (422).
          Contract.check_command("OrquestacionDeSagaConGenServerYPatternMatchingEnElixirPhoenix", command, request.payload, TransactionalSystemElixirPhoenix.JwtTenant.caller_from(authorization))
          result = TransactionalSystemElixirPhoenix.Commands.handle(request)
          conn |> put_status(Map.get(@status, result.status, :ok)) |> json(result)
        rescue
          e in Contract.PayloadError -> conn |> put_status(:unprocessable_entity) |> json(%{detail: e.message, errors: e.errors})
          e in UnknownCommandError -> conn |> put_status(:not_found) |> json(%{detail: e.message})
          e in Contract.ForbiddenError -> conn |> put_status(:forbidden) |> json(%{detail: e.message})
          e in DomainError -> conn |> put_status(:unprocessable_entity) |> json(%{detail: e.message})
        end
    end
  end
end
