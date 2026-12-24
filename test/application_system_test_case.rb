require 'test_helper'

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]

  # Logs in through the form. log_in_here posts directly, outside the browser.
  # The random password avoids Chrome's breached password dialog, which the
  # fixtures' "password" sets off and which swallows later clicks and typing.
  def log_in_as(user)
    user.update!(password: SecureRandom.hex)
    visit login_path
    submit_login_form(user)
  end

  # Fills in the login page that the browser is already on. Needs the user
  # object passed to log_in_as, which holds the password.
  def submit_login_form(user)
    fill_in 'Email address', with: user.email
    fill_in 'Password', with: user.password
    click_button 'Log in'
    assert_link 'Log out'
  end
end
