require 'test_helper'

class UsersStatsTest < ActionDispatch::IntegrationTest
  def setup
    @user = users(:dave)
  end

  ['St. Louis', 'U.S. History', 'AC/DC', 'General'].each do |name|
    test "personal, sample and shared stats links preserve the topic #{name}" do
      previous_sample = ENV['SAMPLE_USER']
      ENV['SAMPLE_USER'] = @user.id.to_s
      @user.update!(share_detailed_stats: true)
      @user.topics.find_or_create_by!(name: name)
      log_in_here @user

      [topic_path(name), sample_topic_path(name), shared_topic_path(@user.shared_stats_name, name)].each do |path|
        get path
        assert_response :success, path
        assert_select '#topic_stats h2', /#{Regexp.escape(name)} topic stats for/
      end
    ensure
      ENV['SAMPLE_USER'] = previous_sample
    end
  end

  test 'stats page display' do
    log_in_here @user
    get stats_path
    assert_template 'stats/show'
    assert_select 'title', 'J! Scorer - Stats'
    assert_select 'h2'
    assert_match @user.games.count.to_s, response.body
    assert_match 'bad-data-modal', response.body
  end
end
