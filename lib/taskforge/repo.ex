defmodule Taskforge.Repo do
  use Ecto.Repo,
    otp_app: :taskforge,
    adapter: Ecto.Adapters.Postgres
end
