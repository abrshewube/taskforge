defmodule TaskforgeWeb.JobsLive.Helpers do
  def status_badge(status) do
    case status do
      "pending" -> "bg-gray-500"
      "processing" -> "bg-blue-500"
      "completed" -> "bg-green-500"
      "failed" -> "bg-red-500"
      "retrying" -> "bg-yellow-500"
      _ -> "bg-gray-500"
    end
  end

  def priority_badge(priority) do
    case priority do
      5 -> "bg-red-700"
      4 -> "bg-orange-600"
      3 -> "bg-yellow-500"
      _ -> "bg-gray-400"
    end
  end
end
