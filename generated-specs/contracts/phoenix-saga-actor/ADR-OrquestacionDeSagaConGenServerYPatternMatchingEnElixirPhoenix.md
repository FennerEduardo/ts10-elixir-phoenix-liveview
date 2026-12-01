# ADR 001: Architecture Decisions for Orquestación de Saga con GenServer y Pattern Matching en Elixir Phoenix

## Status
Accepted

## Context
Project requiring structured implementation matching Gherkin specification.

## Decisions
- **Architecture Style**: Monolith Architecture (MVC / Monolithic) (monolith)
- **Primary Backend Language**: elixir
- **Backend Framework**: phoenix (Elixir 1.18+ (Phoenix ~> 1.8.0))
- **ORM / Persistence**: elixir-orm (ecto_sql ~> 3.12)
- **Validation**: elixir-val (ecto-changeset)
- **Authentication**: jwt-bcrypt (bcrypt cost factor 12, JWT TTL 3600s)
- **Backend Testing Framework**: elixir-test (exunit (standard library))
- **Frontend Framework**: phoenix-liveview
- **Frontend Language**: javascript
- **Frontend Bundler**: vite
- **Frontend Unit Testing**: vitest
- **Frontend E2E Testing**: cypress

## Prohibited Layer Dependencies
Domain core must NOT import:
- `direct SQL string interpolation`
- `global state mutation`
