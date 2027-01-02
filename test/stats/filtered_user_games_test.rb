require 'test_helper'

class FilteredUserGamesTest < ActiveSupport::TestCase
  def setup
    @user = users(:dave)
  end

  test 'returns only games of the given play types' do
    game = @user.games.first
    game.update_columns(play_type: 'kids')

    assert_equal [game.id], game_ids(['kids'])
    assert_equal @user.games.ids.sort, game_ids(%w[regular kids])
  end

  test 'returns no games without play types' do
    assert_empty game_ids([])
  end

  test 'quotes play types' do
    assert_empty game_ids(["x') OR ('1'='1"])
  end

  private

  def game_ids(play_types)
    FilteredUserGames.new(@user, {}, {}, play_types).games.ids.sort
  end
end
