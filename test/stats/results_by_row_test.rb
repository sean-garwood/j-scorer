require 'test_helper'

class ResultsByRowTest < ActiveSupport::TestCase
  # Row n of each round has n daily doubles and 6 - n regular clues. All are
  # right in round one and wrong in round two, so no two rows match.
  EXPECTED = {
    round_one: (1..5).map do |n|
      { 'right' => 6 - n, 'wrong' => 0, 'dd_right' => n, 'dd_wrong' => 0 }
    end,
    round_two: (1..5).map do |n|
      { 'right' => 0, 'wrong' => 6 - n, 'dd_right' => 0, 'dd_wrong' => n }
    end
  }.freeze

  def setup
    @user = users(:steve)
    @user.games.destroy_all
    game = @user.games.create!(show_date: TEST_SHOW_DATE)
    add_sixths(game, 'RoundOneCategory', regular: 3, daily_double: 7)
    add_sixths(game, 'RoundTwoCategory', regular: 1, daily_double: 5)
  end

  test 'puts each result in its own round and row' do
    assert_equal EXPECTED, counts(ResultsByRow.new(@user, ['regular'], '').stats)
  end

  test 'arranges query rows given in any order' do
    rows = %w[RoundOneCategory RoundTwoCategory].product([1, 2, 3, 4, 5]).map do |type, n|
      { 'round_type' => type, 'row_num' => n }
    end
    expected = { round_one: [0] + rows.first(5), round_two: [0] + rows.last(5) }

    [rows, rows.reverse, rows.rotate(3), rows.sort_by { |r| r['row_num'] }].each do |given|
      assert_equal expected, ResultsByRow.arrange(given)
    end
  end

  private

  def add_sixths(game, type, regular:, daily_double:)
    1.upto(6) do |position|
      results = (1..5).to_h do |row|
        ["result#{row}", position <= row ? daily_double : regular]
      end
      game.sixths.create!(type: type, board_position: position, **results)
    end
  end

  def counts(stats)
    stats.transform_values do |rows|
      rows.drop(1).map { |r| r.slice('right', 'wrong', 'dd_right', 'dd_wrong') }
    end
  end
end
