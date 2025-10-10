defmodule Taskforge.CronScheduler do
  @moduledoc """
  GenServer that schedules cron jobs.
  Evaluates cron schedules and enqueues jobs as needed.
  """
  use GenServer

  require Logger

  alias Taskforge.{Repo, Job, JobQueue}
  import Ecto.Query

  @poll_interval 60_000  # Check every minute

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  def init(_) do
    Process.send_after(self(), :check_cron_jobs, @poll_interval)
    {:ok, %{}}
  end

  def handle_info(:check_cron_jobs, state) do
    check_and_schedule_cron_jobs()
    Process.send_after(self(), :check_cron_jobs, @poll_interval)
    {:noreply, state}
  end

  defp check_and_schedule_cron_jobs do
    # Get all jobs with cron schedules
    cron_jobs =
      Job
      |> where([j], not is_nil(j.cron_schedule))
      |> Repo.all()

    now = DateTime.utc_now()

    Enum.each(cron_jobs, fn job ->
      if should_run_cron?(job, now) do
        schedule_cron_job(job)
      end
    end)
  end

  defp should_run_cron?(job, now) do
    case parse_cron_schedule(job.cron_schedule) do
      {:ok, schedule} ->
        matches_schedule?(schedule, now)
      _ ->
        false
    end
  end

  # Simple cron parser: minute hour day month weekday
  # e.g., "*/5 * * * *" means every 5 minutes
  defp parse_cron_schedule(schedule) do
    parts = String.split(schedule, " ")

    if length(parts) == 5 do
      {:ok, %{
        minute: parse_cron_field(Enum.at(parts, 0), 0..59),
        hour: parse_cron_field(Enum.at(parts, 1), 0..23),
        day: parse_cron_field(Enum.at(parts, 2), 1..31),
        month: parse_cron_field(Enum.at(parts, 3), 1..12),
        weekday: parse_cron_field(Enum.at(parts, 4), 0..6)
      }}
    else
      {:error, :invalid_format}
    end
  end

  defp parse_cron_field("*", _range), do: :any
  defp parse_cron_field("*/" <> n, range) do
    interval = String.to_integer(n)
    {:interval, interval, range}
  end
  defp parse_cron_field(value, _range) do
    case Integer.parse(value) do
      {num, _} -> {:value, num}
      _ -> :any
    end
  end

  defp matches_schedule?(schedule, now) do
    matches_field?(schedule.minute, now.minute) &&
      matches_field?(schedule.hour, now.hour) &&
      matches_field?(schedule.day, now.day) &&
      matches_field?(schedule.month, now.month) &&
      matches_field?(schedule.weekday, Date.day_of_week(DateTime.to_date(now)))
  end

  defp matches_field?(:any, _), do: true
  defp matches_field?({:value, val}, current), do: val == current
  defp matches_field?({:interval, interval, _range}, current), do: rem(current, interval) == 0
  defp matches_field?(_, _), do: false

  defp schedule_cron_job(job) do
    # Check if we already have a pending instance of this cron job
    existing =
      Job
      |> where([j], j.cron_job_id == ^job.id)
      |> where([j], j.status in ["pending", "processing", "retrying"])
      |> Repo.one()

    if is_nil(existing) do
      # Create a new job instance
      JobQueue.enqueue(job.worker, job.args, [
        priority: job.priority,
        cron_job_id: job.id
      ])
    end
  end
end
