defmodule Taskforge.Workers.EmailWorker do
  @moduledoc """
  Example worker for sending emails.
  """
  def perform(args) do
    IO.puts("Sending email to: #{args["to"]}")
    IO.puts("Subject: #{args["subject"]}")
    IO.puts("Body: #{args["body"]}")
    # Simulate email sending
    Process.sleep(1000)
    :ok
  end
end
