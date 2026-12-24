require 'application_system_test_case'

class SharingSettingsTest < ApplicationSystemTestCase
  test 'the dialog explains why a name was rejected' do
    user = users(:dave)
    user.games.destroy_all # The stats page can't list the fixture games.
    log_in_as(user)
    visit stats_path
    click_link 'Options'
    find('a[data-target="#sharing-modal"]').click
    fill_in 'user_shared_stats_name', with: 'dave.s'
    click_button 'Save settings'
    assert_selector '#sharing-settings-error li',
                    text: 'Name can only contain letters, numbers, spaces, ' \
                          'hyphens and underscores.'
  end
end
