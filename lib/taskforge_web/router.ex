defmodule TaskforgeWeb.Router do
  use TaskforgeWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {TaskforgeWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", TaskforgeWeb do
    pipe_through :browser

    live "/", JobsLive, :index
    live "/jobs", JobsLive, :index
  end

  # Other scopes may use custom stacks.
  # scope "/api", TaskforgeWeb do
  #   pipe_through :api
  # end
end
