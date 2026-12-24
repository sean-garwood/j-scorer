ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../config/environment', __dir__)
require 'rails/test_help'
ActiveRecord::Migration.maintain_test_schema!

class ActiveSupport::TestCase
  TEST_SHOW_DATE = '2016-08-12'
  parallelize(workers: :number_of_processors)
  # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
  fixtures :all

  # Add more helper methods to be used by all tests here...

  # Returns true if a test user is logged in.
  def logged_in_here?
    !session[:user_id].nil?
  end

  # Logs in a test user.
  def log_in_here(user, options = {})
    password = options[:password] || 'password'
    if integration_test?
      post login_path, params: { session: { email: user.email,
                                            password: password } }
    else
      session[:user_id] = user.id
      session[:password_fingerprint] = user.password_fingerprint
    end
  end

  # Turns on the CSRF check, which the test environment disables.
  def with_forgery_protection
    original = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = original
  end

  private

  # Returns true inside an integration test.
  def integration_test?
    defined?(follow_redirect!)
  end
end
