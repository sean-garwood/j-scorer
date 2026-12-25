require 'test_helper'

class ResultsByRowTest < ActiveSupport::TestCase
  test 'counts each clue in its own round and row' do
    user = users(:steve)
    user.games.destroy_all
    game = user.games.create!(show_date: TEST_SHOW_DATE)

    # Result codes: 1 wrong, 3 right, 5 daily double wrong, 7 daily double right
    game.sixths.create!(type: 'RoundOneCategory', board_position: 1,
                        result1: 3, result5: 7)
    game.sixths.create!(type: 'RoundTwoCategory', board_position: 1,
                        result2: 1, result4: 5)

    stats = ResultsByRow.new(user, ['regular'], '').stats

    assert_equal 1, stats[:round_one][1]['right']
    assert_equal 1, stats[:round_one][5]['dd_right']
    assert_equal 1, stats[:round_two][2]['wrong']
    assert_equal 1, stats[:round_two][4]['dd_wrong']
  end

  # Postgres can return the rows in any order.
  test 'puts shuffled query rows back in order' do
    shuffled = [3, 1, 5, 2, 4].flat_map do |n|
      [{ 'round_type' => 'RoundTwoCategory', 'row_num' => n },
       { 'round_type' => 'RoundOneCategory', 'row_num' => n }]
    end

    stats = ResultsByRow.arrange(shuffled)

    round_one = stats[:round_one].drop(1)
    assert_equal [1, 2, 3, 4, 5], round_one.pluck('row_num')
    assert_equal ['RoundOneCategory'], round_one.pluck('round_type').uniq

    round_two = stats[:round_two].drop(1)
    assert_equal [1, 2, 3, 4, 5], round_two.pluck('row_num')
    assert_equal ['RoundTwoCategory'], round_two.pluck('round_type').uniq
  end
end
