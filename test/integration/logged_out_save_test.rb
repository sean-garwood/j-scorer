require 'test_helper'

class LoggedOutSaveTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:dave)
  end

  def save_params
    { game: { show_date: '2016-08-12',
              final_attributes: { id: '' } } }
  end

  test 'logged-out save is rejected with a message and creates no game' do
    assert_no_difference 'Game.count' do
      post save_path, params: save_params, xhr: true
    end
    assert_response :unauthorized
    assert_equal [GamesController::SAVE_LOGGED_OUT_MESSAGE],
                 response.parsed_body['login']
  end

  test 'logging in after a logged-out save returns to the Game page' do
    post save_path, params: save_params, xhr: true,
         headers: { 'Referer' => game_url(g: '2016-08-12') }
    get login_path
    assert_select '.alert',
                  text: /#{Regexp.escape(GamesController::SAVE_LOGGED_OUT_MESSAGE)}/
    log_in_here(@user)
    assert_redirected_to game_url + "?g=2016-08-12"
    follow_redirect!
    assert_template 'games/game'
    assert_nil session[:forwarding_url]
  end

  test 'logged-out requests to non-game pages still redirect to login' do
    get stats_path
    assert_redirected_to login_url
    assert_equal stats_url, session[:forwarding_url]
  end
end
