defmodule BudgetieWeb.PageController do
  use BudgetieWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
