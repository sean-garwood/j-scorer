require 'test_helper'

class LoggedOutSaveTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:dave)
  end

  def save_params
    { game: { show_date: TEST_SHOW_DATE,
              final_attributes: { id: '' } } }
  end

  test 'logged-out save is rejected with a message and creates no game' do
    assert_no_difference 'Game.count' do
      post save_path, params: save_params, xhr: true
    end
    assert session[:forwarding_url]
    assert_response :unauthorized
    assert_equal login_path, response.location
    assert_equal [GamesController::SAVE_LOGGED_OUT_MESSAGE],
                 response.parsed_body['login']
  end

  test 'logging in after a logged-out save returns to the Game page' do
    post save_path, params: save_params, xhr: true
    get login_path
    assert_select '.alert',
                  text: /#{Regexp.escape(GamesController::SAVE_LOGGED_OUT_MESSAGE)}/
    log_in_here(@user)
    assert_redirected_to game_url
    follow_redirect!
    assert_template 'games/game'
    assert_nil session[:forwarding_url]
  end

  test 'signing up after a logged-out save returns to the Game page' do
    post save_path, params: save_params, xhr: true
    post users_path, params: { user: { email: 'new@example.com',
                                       password: 'password',
                                       password_confirmation: 'password' } }
    assert_redirected_to game_url
    assert_nil session[:forwarding_url]
  end

  test 'resetting a password after a logged-out save returns to the Game page' do
    post save_path, params: save_params, xhr: true
    post forgot_path, params: { password_reset: { email: @user.email } }
    patch reset_path(assigns(:user).reset_token),
          params: { email: @user.email,
                    user: { password: 'foobaz',
                            password_confirmation: 'foobaz' } }
    assert_redirected_to game_url
    assert_nil session[:forwarding_url]
  end

  test 'logged-out save with a stale CSRF token is still a 401' do
    original = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    post save_path, params: save_params, xhr: true,
                    headers: { 'X-CSRF-Token' => 'stale' }
    assert_response :unauthorized
  ensure
    ActionController::Base.allow_forgery_protection = original
  end

  test 'logged-out requests to non-game pages still redirect to login' do
    get stats_path
    assert_redirected_to login_url
    assert_equal stats_url, session[:forwarding_url]
  end
end
