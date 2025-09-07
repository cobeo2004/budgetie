defmodule BudgetieWeb.UserLive.CompleteRegistration do
  use BudgetieWeb, :live_view

  alias Budgetie.Accounts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto max-w-sm">
        <div class="text-center">
          <.header>
            Complete your registration
            <:subtitle>
              Welcome! Please provide your name and create a password to complete your account setup.
            </:subtitle>
          </.header>
        </div>

        <.form for={@form} id="complete_registration_form" phx-submit="save" phx-change="validate">
          <.input
            field={@form[:name]}
            type="text"
            label="Name"
            autocomplete="name"
            required
            phx-mounted={JS.focus()}
          />

          <.input
            field={@form[:password]}
            type="password"
            label="Password"
            autocomplete="new-password"
            required
          />

          <.button phx-disable-with="Completing registration..." class="btn btn-primary w-full">
            Complete registration
          </.button>
        </.form>

        <!-- Auto-login form that gets triggered after successful registration -->
        <form
          :if={assigns[:trigger_auto_login]}
          id="auto_login_form"
          action={~p"/users/log-in"}
          method="post"
          phx-trigger-action={@trigger_auto_login}
        >
          <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
          <input type="hidden" name="user[token]" value={@auto_login_token} />
          <input type="hidden" name="user[remember_me]" value="true" />
          <input type="hidden" name="_action" value="registration_completed" />
        </form>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    if user = Accounts.get_user_by_registration_token(token) do
      changeset = Accounts.change_user_registration(user, %{}, hash_password: false)

      {:ok,
       socket
       |> assign(user: user, token: token, form: to_form(changeset, as: "user"))
       |> assign(trigger_auto_login: false, auto_login_token: nil),
       temporary_assigns: [form: nil]}
    else
      {:ok,
       socket
       |> put_flash(:error, "Registration link is invalid or has expired.")
       |> push_navigate(to: ~p"/users/register")}
    end
  end

  @impl true
  def handle_event("save", %{"user" => user_params}, socket) do
    case Accounts.complete_user_registration(socket.assigns.user, user_params) do
      {:ok, user} ->
        # Delete the registration token after successful completion
        Accounts.delete_user_token_by_context(socket.assigns.user.id, "registration")

        # Create a new login token for automatic login
        {encoded_token, user_token} = Budgetie.Accounts.UserToken.build_email_token(user, "login")
        Budgetie.Repo.insert!(user_token)

        {:noreply,
         socket
         |> assign(:auto_login_token, encoded_token)
         |> assign(:trigger_auto_login, true)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: "user"))}
    end
  end

  def handle_event("validate", %{"user" => user_params}, socket) do
    changeset =
      socket.assigns.user
      |> Accounts.change_user_registration(user_params, hash_password: false)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(changeset, as: "user"))}
  end
end
