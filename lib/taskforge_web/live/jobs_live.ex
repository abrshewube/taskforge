defmodule TaskforgeWeb.JobsLive do
  use TaskforgeWeb, :live_view

  alias Taskforge.{Repo, Job, JobQueue}
  import Ecto.Query
  alias TaskforgeWeb.JobsLive.Helpers

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(Taskforge.PubSub, "jobs")
      schedule_refresh()
    end

    {:ok, assign(socket, jobs: fetch_jobs(), filter: "all")}
  end

  @impl true
  def handle_params(params, _url, socket) do
    filter = Map.get(params, "filter", "all")
    {:noreply, assign(socket, filter: filter, jobs: fetch_jobs(filter))}
  end

  @impl true
  def handle_info(:refresh, socket) do
    schedule_refresh()
    {:noreply, assign(socket, jobs: fetch_jobs(socket.assigns.filter))}
  end

  @impl true
  def handle_info({:job_updated, _job_id}, socket) do
    {:noreply, assign(socket, jobs: fetch_jobs(socket.assigns.filter))}
  end

  @impl true
  def handle_event("enqueue", %{"worker" => worker, "args" => args}, socket) do
    args_map = Jason.decode!(args)

    case JobQueue.enqueue(worker, args_map) do
      {:ok, job} ->
        Phoenix.PubSub.broadcast(Taskforge.PubSub, "jobs", {:job_updated, job.id})
        {:noreply, put_flash(socket, :info, "Job enqueued successfully") |> assign(jobs: fetch_jobs(socket.assigns.filter))}

      {:error, changeset} ->
        {:noreply, put_flash(socket, :error, "Failed to enqueue job: #{inspect(changeset.errors)}")}
    end
  end

  @impl true
  def handle_event("enqueue_delayed", %{"worker" => worker, "args" => args, "delay_seconds" => delay_seconds}, socket) do
    args_map = Jason.decode!(args)
    delay = String.to_integer(delay_seconds)
    scheduled_at = DateTime.add(DateTime.utc_now(), delay, :second)

    case JobQueue.enqueue(worker, args_map, scheduled_at: scheduled_at) do
      {:ok, job} ->
        Phoenix.PubSub.broadcast(Taskforge.PubSub, "jobs", {:job_updated, job.id})
        {:noreply, put_flash(socket, :info, "Delayed job scheduled successfully") |> assign(jobs: fetch_jobs(socket.assigns.filter))}

      {:error, changeset} ->
        {:noreply, put_flash(socket, :error, "Failed to schedule job: #{inspect(changeset.errors)}")}
    end
  end

  @impl true
  def handle_event("enqueue_cron", %{"worker" => worker, "args" => args, "cron_schedule" => cron_schedule}, socket) do
    args_map = Jason.decode!(args)

    case JobQueue.schedule_cron(worker, args_map, cron_schedule) do
      {:ok, job} ->
        Phoenix.PubSub.broadcast(Taskforge.PubSub, "jobs", {:job_updated, job.id})
        {:noreply, put_flash(socket, :info, "Cron job scheduled successfully") |> assign(jobs: fetch_jobs(socket.assigns.filter))}

      {:error, changeset} ->
        {:noreply, put_flash(socket, :error, "Failed to schedule cron job: #{inspect(changeset.errors)}")}
    end
  end

  defp fetch_jobs(filter \\ "all") do
    base_query = Job |> order_by([j], [desc: j.inserted_at]) |> limit(100)

    query =
      case filter do
        "pending" -> where(base_query, [j], j.status == "pending")
        "processing" -> where(base_query, [j], j.status == "processing")
        "completed" -> where(base_query, [j], j.status == "completed")
        "failed" -> where(base_query, [j], j.status == "failed")
        "retrying" -> where(base_query, [j], j.status == "retrying")
        _ -> base_query
      end

    Repo.all(query)
  end

  defp schedule_refresh do
    Process.send_after(self(), :refresh, 2000)
  end
end
