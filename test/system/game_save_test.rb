require 'application_system_test_case'

class GameSaveTest < ApplicationSystemTestCase
  TOPIC_BOX = 'topic-area-1'.freeze
  TOPIC = 'Potent potables'.freeze

  def setup
    @user = users(:dave)
    log_in_as(@user)
    visit game_path(g: TEST_SHOW_DATE)
    assert_selector '#save-link', text: 'Save game'
  end

  test 'saving stores the game' do
    fill_in TOPIC_BOX, with: TOPIC
    click_save
    assert_selector '#save-link', text: 'Saved!'
    game = @user.games.find_by!(game_id: TEST_SHOW_DATE)
    assert_equal TOPIC,
                 game.sixths.find_by!(type: 'RoundOneCategory',
                                      board_position: 1).topics_string
  end

  test 'a logged-out save keeps the game through login' do
    fill_in TOPIC_BOX, with: TOPIC
    log_out_in_background
    click_save
    log_back_in
    assert_field TOPIC_BOX, with: TOPIC

    click_save
    assert_selector '#save-link', text: 'Saved!'
  end

  test 'text still being typed when a save fails is kept through login' do
    log_out_in_background
    fill_in TOPIC_BOX, with: TOPIC
    # A real click would move focus and store the text before the save.
    execute_script("$('#save-link').trigger('click')")
    log_back_in
    assert_field TOPIC_BOX, with: TOPIC
  end

  test 'a logged-out save stays on the page if the game cannot be stored' do
    execute_script(<<~JS)
      Storage.prototype.setItem = function() { throw new Error( "full" ); };
    JS
    # Too big for the cookie fallback, which holds about 4 KB.
    big_topic = 'x' * 5000
    fill_in TOPIC_BOX, with: big_topic
    log_out_in_background

    accept_alert(/could not store a copy of your game/) { click_save }
    assert_current_path game_path(g: TEST_SHOW_DATE)
    assert_field TOPIC_BOX, with: big_topic
  end

  private

  # The save link has no href, so click_link does not find it.
  def click_save
    find('#save-link').click
  end

  # Drops the session and remember cookies without leaving the page.
  def log_out_in_background
    page.driver.browser.manage.delete_all_cookies
  end

  # Logs in on the page that a logged-out save leads to.
  def log_back_in
    assert_current_path login_path
    assert_text GamesController::SAVE_LOGGED_OUT_MESSAGE
    submit_login_form(@user)
    assert_current_path game_path
  end
end
