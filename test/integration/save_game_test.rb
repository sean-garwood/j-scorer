require 'test_helper'

class SaveGameTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:dave)
    log_in_here(@user)
  end

  def categories
    %w[RoundOneCategory RoundTwoCategory].flat_map do |type|
      (1..6).map { |position| { type:, board_position: position } }
    end
  end

  def save_game(sixths: categories, final_id: '', headers: {}, **attributes)
    post save_path, xhr: true, headers: headers, params: {
      game: { show_date: TEST_SHOW_DATE, play_type: 'regular',
              sixths_attributes: sixths,
              final_attributes: { id: final_id }, **attributes }
    }
  end

  test 'first save creates one game and returns its category ids in order' do
    assert_difference '@user.games.count', 1 do
      save_game(sixths: categories.reverse)
    end
    assert_response :success
    game = @user.games.find_by(game_id: TEST_SHOW_DATE)
    assert_equal game.sixths.map(&:id) + [game.final.id],
                 response.parsed_body['ids']
  end

  test 'first save with a validation error creates no game' do
    assert_no_difference ['Game.count', 'Sixth.count', 'Final.count'] do
      save_game(play_type: 'nonsense')
    end
    assert_response :conflict
  end

  test 'later save with a validation error leaves the game unchanged' do
    save_game
    game = @user.games.find_by(game_id: TEST_SHOW_DATE)
    assert_no_difference ['Game.count', 'Sixth.count', 'Final.count'] do
      save_game(sixths: [], final_id: game.final.id, play_type: 'nonsense')
    end
    assert_response :conflict
    assert_equal 'regular', game.reload.play_type
  end

  # No category has id 0, so the update raises RecordNotFound.
  test 'first save with a nonexistent category id creates no game' do
    assert_no_difference ['Game.count', 'Sixth.count', 'Final.count'] do
      save_game(sixths: [{ id: 0, type: 'RoundOneCategory',
                           board_position: 1 }])
    end
    assert_response :conflict
    assert_equal ['No match'], response.parsed_body['final_id']
  end

  test 'a rejected save does not use up the save throttle' do
    with_throttle_store do
      save_game(final_id: finals(:fone).id)
      assert_response :bad_request
      save_game
      assert_response :success
    end
  end

  test 'a successful save uses up the save throttle' do
    with_throttle_store do
      save_game
      assert_response :success
      2.times do
        save_game
        assert_response :too_many_requests
      end
    end
  end

  test 'a save with a stale CSRF token is a 422 and can be retried at once' do
    with_throttle_store do
      with_forgery_protection do
        assert_no_difference 'Game.count' do
          save_game(headers: { 'X-CSRF-Token' => 'stale' })
        end
        assert_response :unprocessable_entity
      end
      save_game
      assert_response :success
    end
  end

  private

  # The test environment's null store never counts requests. Freezing time keeps
  # the requests within one throttle period.
  def with_throttle_store(&block)
    original = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    freeze_time(&block)
  ensure
    Rack::Attack.cache.store = original
  end
end
