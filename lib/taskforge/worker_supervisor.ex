defmodule Taskforge.WorkerSupervisor do
  @moduledoc """
  Supervisor for job workers.
  """
  use Supervisor

  def start_link(_opts) do
    Supervisor.start_link(__MODULE__, [], name: __MODULE__)
  end

  @impl true
  def init(_opts) do
    children = [
      {Task.Supervisor, name: Taskforge.WorkerTaskSupervisor}
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end
end
