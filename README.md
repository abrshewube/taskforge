# TaskForge — Background Job Scheduler

A mini clone of Oban or Sidekiq, built with Elixir OTP for queuing and processing background jobs.

## Features

- ✅ **Job Queue**: Create and enqueue background jobs
- ✅ **Retries**: Automatic retry with exponential backoff
- ✅ **Delayed Jobs**: Schedule jobs to run at a specific time
- ✅ **Job Prioritization**: Priority-based job processing
- ✅ **Cron Jobs**: Schedule recurring jobs using cron syntax
- ✅ **Web Dashboard**: Real-time monitoring of jobs via Phoenix LiveView
- ✅ **Worker Supervision**: Robust supervision tree for job execution
- ✅ **Error Handling**: Comprehensive error tracking and reporting

## Tech Stack

- **Elixir OTP**: GenServer, Supervisor for job queue management
- **Ecto + PostgreSQL**: Persistent job storage
- **Phoenix**: Web dashboard with LiveView for real-time updates
- **Tailwind CSS**: Modern, responsive UI

## Setup

1. **Install dependencies**:
   ```bash
   cd taskforge
   mix deps.get
   ```

2. **Set up the database**:
   ```bash
   mix ecto.create
   mix ecto.migrate
   ```

3. **Start the server**:
   ```bash
   mix phx.server
   ```

4. **Access the dashboard**:
   Open http://localhost:4000 in your browser

## Usage

### Enqueueing Jobs

#### Simple Job
```elixir
Taskforge.JobQueue.enqueue("Taskforge.Workers.EmailWorker", %{
  "to" => "user@example.com",
  "subject" => "Hello",
  "body" => "World"
})
```

#### Delayed Job
```elixir
scheduled_at = DateTime.add(DateTime.utc_now(), 3600, :second)

Taskforge.JobQueue.enqueue("Taskforge.Workers.EmailWorker", %{
  "to" => "user@example.com"
}, scheduled_at: scheduled_at)
```

#### Priority Job
```elixir
Taskforge.JobQueue.enqueue("Taskforge.Workers.EmailWorker", %{
  "to" => "user@example.com"
}, priority: 5)  # Higher priority (0-5)
```

#### Cron Job
```elixir
Taskforge.JobQueue.schedule_cron(
  "Taskforge.Workers.EmailWorker",
  %{"to" => "user@example.com"},
  "*/5 * * * *"  # Every 5 minutes
)
```

### Creating Workers

Workers are simple modules that implement a `perform/1` function:

```elixir
defmodule MyApp.Workers.MyWorker do
  def perform(args) do
    # Your job logic here
    IO.puts("Processing with args: #{inspect(args)}")
    :ok
  end
end
```

## Architecture

- **JobQueue**: GenServer that polls for pending jobs and dispatches them
- **WorkerSupervisor**: Supervisor tree for managing worker tasks
- **CronScheduler**: GenServer that evaluates cron schedules and enqueues jobs
- **Job Schema**: Ecto schema for job persistence
- **JobsLive**: Phoenix LiveView dashboard for monitoring

## Job Statuses

- `pending`: Job is queued and waiting to be processed
- `processing`: Job is currently being executed
- `completed`: Job finished successfully
- `failed`: Job failed after exhausting retries
- `retrying`: Job is scheduled for retry

## Database Schema

Jobs are stored with the following fields:
- `worker`: Module name of the worker to execute
- `args`: Map of arguments for the worker
- `status`: Current status of the job
- `priority`: Priority level (0-5)
- `scheduled_at`: When to run the job (for delayed jobs)
- `max_retries`: Maximum number of retry attempts
- `retry_count`: Current retry count
- `error_message`: Error message if job failed
- `error_stacktrace`: Stacktrace if job failed
- `cron_schedule`: Cron expression for recurring jobs

## Configuration

Database configuration is in `config/config.exs`. Update it to match your PostgreSQL setup:

```elixir
config :taskforge, Taskforge.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "taskforge_dev"
```

## License

MIT
