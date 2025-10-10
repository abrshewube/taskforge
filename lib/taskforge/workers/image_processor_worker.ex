defmodule Taskforge.Workers.ImageProcessorWorker do
  @moduledoc """
  Example worker for processing images.
  """
  def perform(args) do
    IO.puts("Processing image: #{args["image_path"]}")
    IO.puts("Resize to: #{args["width"]}x#{args["height"]}")
    # Simulate image processing
    Process.sleep(2000)
    :ok
  end
end
