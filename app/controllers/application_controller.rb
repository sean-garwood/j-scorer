class ApplicationController < ActionController::Base
  # Prevent CSRF attacks by raising an exception.
  # For APIs, you may want to use :null_session instead.
  protect_from_forgery with: :exception
  include SessionsHelper

  add_flash_types :danger

  before_action :check_domain

  private

  def check_domain
    if Rails.env.production? &&
       ENV['PROPER_DOMAIN'] &&
       request.host.casecmp(ENV['PROPER_DOMAIN']) != 0

      proper_url = "https://#{ENV['PROPER_DOMAIN']}#{request.fullpath}"
      redirect_to proper_url, status: :moved_permanently, allow_other_host: true
    end
  end

  # Confirms that a user is logged in.
  def logged_in_user
    return 'OK' if logged_in?
    store_location
    redirect_to login_url, danger: 'Please log in.'
  end

  # The same, but without rerouting after login.
  def dump_anonymous_user
    return 'OK' if logged_in?
    redirect_to login_url,
                danger: 'You must be logged in to perform this action.'
  end
end
