require 'test_helper'

# Note: This needs to inherit from IntegrationTest to pull in the
#       fixture_file_upload method.
class RestoreFromBackupJobTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:dave)
    backup_file = fixture_file_upload('utoc_backup.jscor', 'application/octet-stream')
    @games = BackupsController.new.parse_file(backup_file)
  end

  test 'should succeed when given a good file' do
    log_in_here(@user)
    assert_difference '@user.games.count', 1 do
      RestoreFromBackupJob.perform_now(@user, @games)
    end
  end

  test 'restoring the same file twice creates its games once' do
    assert_restored(1) { 2.times { restore(@games) } }
  end

  test 'skips a game whose date played has sub-minute precision' do
    @user.games.destroy_all # The fixture games are too incomplete to back up.
    restore(@games)
    @user.games.first.update!(date_played: Time.utc(2020, 1, 3, 4, 5, 6.789123r))
    assert_restored(0) { restore(backup_of(@user)) }
  end

  test 'skips a game whose date played has another UTC offset' do
    restore(@games)
    @games.first[:date_played] = '2016-06-01T18:00:00.000Z'
    assert_restored(0) { restore(@games) }
  end

  test 'restores a game with the same date played but another show date' do
    restore(@games)
    @games.first[:show_date] = '2005-05-26'
    assert_restored(1) { restore(@games) }
  end

  test 'skips a game whose score was edited and keeps the edit' do
    restore(@games)
    game = @user.games.find_by!(play_type: 'utoc')
    game.update!(round_one_score: 5)
    assert_restored(0) { restore(@games) }
    assert_equal 5, game.reload.round_one_score
  end

  test 'restores a game whose show date was changed after the backup' do
    restore(@games)
    @user.games.find_by!(play_type: 'utoc').update!(show_date: '2005-05-26')
    assert_restored(1) { restore(@games) }
  end

  test 'restores undated games with the same show date but other scores' do
    games = [undated_game, undated_game(round_one_score: 1)]
    assert_restored(2) { restore(games) }
    assert_restored(1) { restore([undated_game(round_one_score: 2)]) }
  end

  test 'skips undated games already in the account' do
    restore([undated_game])
    assert_restored(0) { restore([undated_game]) }
    assert_restored(0) { restore([undated_game.except(:date_played)]) }
  end

  # The placeholder date shifts by 58 seconds each time it goes through a
  # backup file, so a second-generation backup has to match as well.
  test 'skips undated games after repeated backups' do
    @user.games.destroy_all # The fixture games are too incomplete to back up.
    restore([undated_game])
    first_backup = backup_of(@user)
    @user.games.destroy_all
    restore(first_backup)
    second_backup = backup_of(@user)
    assert_restored(0) { restore(first_backup) }
    assert_restored(0) { restore(second_backup) }
  end

  test 'restores both games in a file that share date played and show date' do
    assert_restored(2) { restore(@games * 2) }
  end

  test 'skipped games count towards progress' do
    restore(@games)
    new_game = @games.first.merge(show_date: '2005-05-26')
    job = RestoreFromBackupJob.new(@user, @games + [new_game])
    job.perform_now
    status = ActiveJob::Status.get(job.job_id)
    assert_predicate status, :completed?
    assert_equal({ progress: 2, total: 2, skipped: 1 },
                 status.read.slice(:progress, :total, :skipped))
  end

  private

  def restore(games)
    RestoreFromBackupJob.perform_now(@user, games)
  end

  def assert_restored(count, &)
    assert_difference('@user.games.count', count, &)
  end

  def undated_game(changes = {})
    @games.first.merge(date_played: nil, **changes)
  end

  # The games as they come out of a real backup file.
  def backup_of(user)
    job = CreateBackupJob.new(user.reload)
    path = CreateBackupJob.path_for(user, job.job_id)
    job.perform_now
    File.open(path) { |file| BackupsController.new.parse_file(file) }
  ensure
    FileUtils.rm_f(path)
  end
end
