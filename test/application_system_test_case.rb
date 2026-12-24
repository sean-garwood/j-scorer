require 'test_helper'

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome,
                       screen_size: [1400, 1400] do |options|
    # Logging in with the fixtures' "password" makes Chrome open a breached
    # password dialog, which swallows later clicks and typing.
    options.add_preference('profile.password_manager_leak_detection', false)
  end

  # Capybara 3.40's reset between tests fails on Chrome 159 ("* is not a valid
  # URL"). A new browser per test avoids it, and starts with no cookies or
  # localStorage. A teardown block would run too late, after the reset.
  def before_teardown
    super
  ensure
    Capybara.current_session.quit
  end

  # Logs in through the form. log_in_here posts directly, outside the browser.
  def log_in_as(user, password: 'password')
    visit login_path
    submit_login_form(user, password: password)
  end

  # Fills in the login page that the browser is already on.
  def submit_login_form(user, password: 'password')
    fill_in 'Email address', with: user.email
    fill_in 'Password', with: password
    click_button 'Log in'
    assert_link 'Log out'
  end
end
