defmodule Taskforge.Job do
  use Ecto.Schema
  import Ecto.Changeset

  @statuses ["pending", "processing", "completed", "failed", "retrying"]
  @priorities [0, 1, 2, 3, 4, 5]

  schema "jobs" do
    field :worker, :string
    field :args, :map, default: %{}
    field :status, :string, default: "pending"
    field :priority, :integer, default: 0
    field :scheduled_at, :utc_datetime
    field :max_retries, :integer, default: 3
    field :retry_count, :integer, default: 0
    field :error_message, :string
    field :error_stacktrace, :string
    field :started_at, :utc_datetime
    field :completed_at, :utc_datetime
    field :cron_schedule, :string
    field :cron_job_id, :integer

    timestamps(type: :utc_datetime)
  end

  def changeset(job, attrs \\ %{}) do
    job
    |> cast(attrs, [
      :worker,
      :args,
      :status,
      :priority,
      :scheduled_at,
      :max_retries,
      :retry_count,
      :error_message,
      :error_stacktrace,
      :started_at,
      :completed_at,
      :cron_schedule,
      :cron_job_id
    ])
    |> validate_required([:worker, :args])
    |> validate_inclusion(:status, @statuses)
    |> validate_inclusion(:priority, @priorities)
  end

  def pending?(job), do: job.status == "pending"
  def processing?(job), do: job.status == "processing"
  def completed?(job), do: job.status == "completed"
  def failed?(job), do: job.status == "failed"
  def retrying?(job), do: job.status == "retrying"
  def can_retry?(job), do: job.retry_count < job.max_retries
end
