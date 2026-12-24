require 'test_helper'

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]

  # Logs in through the form.
  def log_in_as(user)
    user.update!(password: SecureRandom.hex)
    visit login_path
    submit_login_form(user)
  end

  def submit_login_form(user)
    fill_in 'Email address', with: user.email
    fill_in 'Password', with: user.password
    click_button 'Log in'
    assert_link 'Log out'
  end
end
