defmodule Taskforge.Repo.Migrations.CreateJobs do
  use Ecto.Migration

  def change do
    create table(:jobs) do
      add :worker, :string, null: false
      add :args, :map, null: false, default: %{}
      add :status, :string, null: false, default: "pending"
      add :priority, :integer, null: false, default: 0
      add :scheduled_at, :utc_datetime, null: true
      add :max_retries, :integer, null: false, default: 3
      add :retry_count, :integer, null: false, default: 0
      add :error_message, :text, null: true
      add :error_stacktrace, :text, null: true
      add :started_at, :utc_datetime, null: true
      add :completed_at, :utc_datetime, null: true
      add :cron_schedule, :string, null: true
      add :cron_job_id, :integer, null: true

      timestamps(type: :utc_datetime)
    end

    create index(:jobs, [:status])
    create index(:jobs, [:priority])
    create index(:jobs, [:scheduled_at])
    create index(:jobs, [:status, :priority, :scheduled_at])
    create index(:jobs, [:cron_job_id])
  end
end
