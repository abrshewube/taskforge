defmodule TaskforgeWeb.PageController do
  use TaskforgeWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
