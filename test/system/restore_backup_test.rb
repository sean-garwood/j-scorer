require 'application_system_test_case'

class RestoreBackupTest < ApplicationSystemTestCase
  include ActiveJob::TestHelper

  test 'restoring reports restored and skipped games separately' do
    user = users(:dave)
    user.games.destroy_all # The stats page can't list the fixture games.
    log_in_as(user)
    restore_backup
    assert_text 'Complete! Games restored: 1. Games skipped: 0.'
    restore_backup
    assert_text 'Complete! Games restored: 0. Games skipped: 1.'
  end

  private

  def restore_backup
    visit stats_path
    click_link 'Options'
    find('a[data-target="#restore-modal"]').click
    assert_text 'Games already in your account are skipped'
    attach_file 'backup_file', file_fixture('utoc_backup.jscor')
    perform_enqueued_jobs { click_button('Restore') and assert_text('Complete!') }
  end
end
