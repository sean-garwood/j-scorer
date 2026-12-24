module SessionsHelper
  # Logs in the given user.
  def log_in(user)
    session[:user_id] = user.id
    session[:password_fingerprint] = user.password_fingerprint
  end

  # Remembers a user in a persistent session.
  # TODO: Make it so logging in from elsewhere doesn't change the remember
  # token, effectively logging the user out from anywhere else.
  # see Issue #153
  def remember(user)
    user.remember
    set_remember_cookies(user, user.remember_token)
  end

  # Returns the user via the current session or a remember token cookie.
  def current_user
    if (user_id = session[:user_id])
      user = get_current_user_from_session(user_id)
      return user if user
    end
    if (user_id = cookies.signed[:user_id])
      get_current_user_from_cookie(user_id)
    end
  end

  # Returns true if the given user is the current user.
  def current_user?(user)
    user == current_user
  end

  # Returns true if a user is logged in, false otherwise.
  def logged_in?
    !current_user.nil?
  end

  # Forgets a persistent session.
  def forget(user)
    user.forget
    cookies.delete(:user_id)
    cookies.delete(:remember_token)
  end

  # Logs out the current user.
  def log_out
    forget(current_user)
    clear_login_session
    @current_user = nil
  end

  # Redirects to the stored location (or to the default).
  def redirect_back_or(default)
    redirect_to(session[:forwarding_url] || default)
    session.delete(:forwarding_url)
  end

  # Stores the URL that the user was trying to access.
  def store_location
    session[:forwarding_url] = request.url if request.get?
  end

  private

  def set_remember_cookies(user, token)
    cookies.permanent.signed[:user_id] = { value: user.id, httponly: true }
    cookies.permanent[:remember_token] = { value: token, httponly: true }
  end

  def clear_login_session
    session.delete(:user_id)
    session.delete(:password_fingerprint)
  end

  def get_current_user_from_session(user_id)
    return @current_user if @current_user

    user = User.find_by(id: user_id)
    # The user may have been deleted, or the password changed, since the
    # session began.
    unless user&.password_fingerprint?(session[:password_fingerprint])
      clear_login_session
      return
    end

    @current_user = user

    logger.info do
      "User #{user_id} (#{@current_user.email}) inferred from session."
    end
    @current_user
  end

  def get_current_user_from_cookie(user_id)
    user = User.find_by(id: user_id)
    return unless user&.authenticated?(:remember, cookies[:remember_token])

    log_in user
    # Reissued so that cookies set before they were HttpOnly are replaced.
    set_remember_cookies(user, cookies[:remember_token])
    logger.info { "Logged in user #{user_id} (#{user.email}) via cookie." }
    @current_user = user
  end
end
