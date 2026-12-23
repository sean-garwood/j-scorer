require 'test_helper'

class SaveGameTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:dave)
    log_in_here(@user)
  end

  def categories
    %w[RoundOneCategory RoundTwoCategory].flat_map do |type|
      (1..6).map { |position| { type: type, board_position: position } }
    end
  end

  def save_game(sixths: categories, final_id: '', **attributes)
    post save_path, xhr: true, params: {
      game: { show_date: '2016-08-12', play_type: 'regular',
              sixths_attributes: sixths,
              final_attributes: { id: final_id }, **attributes }
    }
  end

  test 'first save creates one game and returns its category ids in order' do
    assert_difference '@user.games.count', 1 do
      save_game(sixths: categories.reverse)
    end
    assert_response :success
    game = @user.games.find_by(game_id: '2016-08-12')
    assert_equal game.sixths.map(&:id) + [game.final.id],
                 response.parsed_body['ids']
  end

  test 'first save with a validation error creates no game' do
    assert_no_difference ['Game.count', 'Sixth.count', 'Final.count'] do
      save_game(play_type: 'nonsense')
    end
    assert_response :conflict
  end

  test 'first save with an unknown category id creates no game' do
    assert_no_difference ['Game.count', 'Sixth.count', 'Final.count'] do
      save_game(sixths: [{ id: 0, type: 'RoundOneCategory',
                           board_position: 1 }])
    end
    assert_response :conflict
    assert_equal ['No match'], response.parsed_body['final_id']
  end
end
