require 'test_helper'

# Each test commits from two connections, so transactional tests are off. Rails
# then reloads the fixtures for the tests that follow.
class ConcurrentGameWritesTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  def setup
    @user = users(:dave)
  end

  test 'a save keeps a topic that a concurrent destroy orphans' do
    old = create_game('2016-08-12', 'History')
    saved = overlap(-> { Game.find(old.id).destroy! },
                    -> { create_game('2016-08-15', 'History') })

    assert_equal ['History'], topic_names(saved)
  end

  test 'a destroy keeps a topic that a concurrent save attaches' do
    old = create_game('2016-08-12', 'History')
    saved = nil
    overlap(-> { saved = create_game('2016-08-15', 'History') },
            -> { Game.find(old.id).destroy! })

    assert_not Game.exists?(old.id)
    assert_equal ['History'], topic_names(saved)
  end

  test 'concurrent saves share a new topic' do
    saved = overlap(-> { create_game('2016-08-12', 'Opera') },
                    -> { create_game('2016-08-15', 'opera') })

    assert_equal ['Opera'], topic_names(saved)
    assert_equal 2, @user.topics.find_by!(name: 'Opera').sixths.count
  end

  private

  def create_game(show_date, topics_string)
    User.find(@user.id).games.create!(
      show_date:, play_type: 'regular',
      sixths_attributes: [{ type: 'RoundOneCategory', board_position: 1,
                            topics_string: }]
    )
  end

  def topic_names(game)
    Game.find(game.id).sixths.first.topics.map(&:name)
  end

  # Runs `second` while the transaction around `first` is still open, and
  # commits `first` once `second` finishes or waits on a lock. Returns the value
  # of `second`.
  def overlap(first, second)
    thread = nil
    Game.transaction do
      first.call
      thread = Thread.new { Game.with_connection { second.call } }
      thread.report_on_exception = false
      wait_until { !thread.alive? || waiting_on_lock? }
    end
    thread.value
  end

  # Reads pg_locks because pg_stat_activity does not change in a transaction.
  def waiting_on_lock?
    Game.uncached do
      Game.connection.select_value(<<~SQL)
        SELECT EXISTS (SELECT 1 FROM pg_locks
                       WHERE NOT granted
                         AND pg_backend_pid() = ANY (pg_blocking_pids(pid)))
      SQL
    end
  end

  def wait_until
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 5
    until yield
      flunk 'timed out' if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline
      sleep 0.01
    end
  end
end
