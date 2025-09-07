defmodule Budgetie.Repo do
  use Ecto.Repo,
    otp_app: :budgetie,
    adapter: Ecto.Adapters.Postgres
end
