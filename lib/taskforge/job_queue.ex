defmodule Taskforge.JobQueue do
  @moduledoc """
  GenServer that manages the job queue.
  Polls for available jobs and dispatches them to workers.
  """
  use GenServer

  require Logger

  alias Taskforge.{Repo, Job}
  import Ecto.Query

  @poll_interval 1_000  # Poll every second
  @worker_pool_size 5

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  def enqueue(worker, args, opts \\ []) do
    priority = Keyword.get(opts, :priority, 0)
    scheduled_at = Keyword.get(opts, :scheduled_at)
    max_retries = Keyword.get(opts, :max_retries, 3)

    %Job{}
    |> Job.changeset(%{
      worker: worker,
      args: args,
      priority: priority,
      scheduled_at: scheduled_at,
      max_retries: max_retries
    })
    |> Repo.insert()
  end

  def schedule_cron(worker, args, cron_schedule, opts \\ []) do
    priority = Keyword.get(opts, :priority, 0)
    cron_job_id = Keyword.get(opts, :cron_job_id)

    %Job{}
    |> Job.changeset(%{
      worker: worker,
      args: args,
      priority: priority,
      cron_schedule: cron_schedule,
      cron_job_id: cron_job_id,
      status: "pending"
    })
    |> Repo.insert()
  end

  def init(_) do
    Process.send_after(self(), :poll, @poll_interval)
    {:ok, %{active_jobs: 0, max_jobs: @worker_pool_size}}
  end

  def handle_info(:poll, state) do
    state = process_available_jobs(state)
    Process.send_after(self(), :poll, @poll_interval)
    {:noreply, state}
  end

  def handle_info({:job_completed, _job_id}, state) do
    {:noreply, %{state | active_jobs: max(0, state.active_jobs - 1)}}
  end

  def handle_info({:job_failed, _job_id}, state) do
    {:noreply, %{state | active_jobs: max(0, state.active_jobs - 1)}}
  end

  def handle_info({:retry_job, job_id}, state) do
    job = Repo.get(Job, job_id)

    if job && job.status == "retrying" do
      job
      |> Job.changeset(%{status: "pending"})
      |> Repo.update()

      handle_cast({:process_job, job}, state)
    else
      {:noreply, state}
    end
  end

  defp process_available_jobs(state) do
    if state.active_jobs < state.max_jobs do
      available_slots = state.max_jobs - state.active_jobs

      jobs =
        Job
        |> where([j], j.status == "pending")
        |> where([j], is_nil(j.scheduled_at) or j.scheduled_at <= ^DateTime.utc_now())
        |> order_by([j], [desc: j.priority, asc: j.inserted_at])
        |> limit(^available_slots)
        |> Repo.all()

      Enum.each(jobs, fn job ->
        GenServer.cast(self(), {:process_job, job})
      end)

      %{state | active_jobs: state.active_jobs + length(jobs)}
    else
      state
    end
  end

  def handle_cast({:process_job, job}, state) do
    # Update job status to processing
    job
    |> Job.changeset(%{
      status: "processing",
      started_at: DateTime.utc_now()
    })
    |> Repo.update()

    # Dispatch to worker
    Task.Supervisor.start_child(Taskforge.WorkerTaskSupervisor, fn ->
      execute_job(job)
    end)

    {:noreply, state}
  end

  defp execute_job(job) do
    try do
      # Dynamically call the worker module
      worker_module = String.to_existing_atom("Elixir.#{job.worker}")
      apply(worker_module, :perform, [job.args])

      # Mark as completed
      job
      |> Job.changeset(%{
        status: "completed",
        completed_at: DateTime.utc_now()
      })
      |> Repo.update()

      send(JobQueue, {:job_completed, job.id})
    rescue
      error ->
        handle_job_error(job, error)
    catch
      :exit, reason ->
        handle_job_error(job, %RuntimeError{message: "Process exited: #{inspect(reason)}"})
      :throw, reason ->
        handle_job_error(job, %RuntimeError{message: "Process threw: #{inspect(reason)}"})
    end
  end

  defp handle_job_error(job, error) do
    error_message = Exception.message(error)
    stacktrace = "Stacktrace unavailable"

    if Job.can_retry?(job) do
      # Schedule retry
      retry_count = job.retry_count + 1
      delay = :math.pow(2, retry_count) |> round() |> Kernel.*(1000)  # Exponential backoff

      scheduled_at = DateTime.add(DateTime.utc_now(), delay, :millisecond)

      job
      |> Job.changeset(%{
        status: "retrying",
        retry_count: retry_count,
        error_message: error_message,
        error_stacktrace: stacktrace,
        scheduled_at: scheduled_at
      })
      |> Repo.update()

      # Move back to pending after delay
      Process.send_after(self(), {:retry_job, job.id}, delay)
    else
      # Mark as failed
      job
      |> Job.changeset(%{
        status: "failed",
        error_message: error_message,
        error_stacktrace: stacktrace,
        completed_at: DateTime.utc_now()
      })
      |> Repo.update()
    end

    send(JobQueue, {:job_failed, job.id})
  end
end
