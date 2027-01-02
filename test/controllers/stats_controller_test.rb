require 'test_helper'

class StatsControllerTest < ActionController::TestCase
  def setup
    @user = users(:dave)
    @other_user = users(:steve)
    ENV['SAMPLE_USER'] = @user.id.to_s
  end

  test 'should redirect show (stats page) when not logged in' do
    get :show
    assert_not flash.empty?
    assert_redirected_to login_url
  end

  test 'should show stats page when logged in' do
    log_in_here(@user)
    get :show
    assert flash.empty?
    assert_response :success
  end

  test 'should format dates on topic page' do
    # category_topics fixtures lack category_type, so link one here.
    CategoryTopic.create!(category: sixths(:jone), topic: topics(:highbrow))
    log_in_here(@user)
    get :topic, params: { topic: topics(:highbrow).name }
    assert_select 'td', '2005-09-19'
    assert_select 'td', '2005-09-19, 12:30 pm'
  end

  test 'should get sample when not logged in' do
    get :sample
    assert_response :success
    assert_includes response.body, @user.email
  end

  test 'should get sample when logged in as sample user' do
    log_in_here(@user)
    get :sample
    assert_response :success
    assert_includes response.body, @user.email
  end

  test 'should get sample when logged in as different user' do
    log_in_here(@other_user)
    get :sample
    assert_response :success
    assert_includes response.body, @user.email
  end

  test 'should get valid shared page when not logged in' do
    get :shared, params: { user: @user.shared_stats_name }
    assert_response :success
  end

  test 'shared page keeps an older unsafe name inside its attribute' do
    name = %q(x" onmouseover=alert(1) y='z')
    @user.update_columns(shared_stats_name: name)
    get :shared, params: { user: name }
    assert_response :success
    assert_select '#games[onmouseover]', count: 0
    assert_select '#games[data-name=?]', name
  end

  test 'should get valid shared page when logged in as self' do
    log_in_here(@user)
    get :shared, params: { user: @user.shared_stats_name }
    assert_response :success
  end

  test 'should get valid shared page when logged in as other' do
    log_in_here(@other_user)
    get :shared, params: { user: @user.shared_stats_name }
    assert_response :success
  end

  test 'should 404 invalid shared page when not logged in' do
    get :shared, params: { user: 'BadName' }
    assert_response :not_found
  end

  test 'should 404 invalid shared page when logged in' do
    log_in_here(@user)
    get :shared, params: { user: 'BadName' }
    assert_response :not_found
  end

  test 'should display sample even when bad params are passed' do
    get :sample, params: { play_types: 'utoc,xxx',
                           show_date_preposition: 'since',
                           show_date_from: 'not-a-date' }
    assert_response :success
    assert_includes response.body, @user.email
  end

  test 'should list only games of the chosen play types' do
    { 'regular' => @user.games.count, 'kids' => 0, 'not_a_type' => 0 }.each do |type, count|
      get :sample_games, params: { play_types: type, rerun_status: 'all' }, xhr: true
      assert_response :success, type
      assert_select '#gameTable tbody tr', { count: count }, type
    end
  end

  test 'should redirect topic when not logged in' do
    get :topic, params: { topic: 'InQuotes' }
    assert_not flash.empty?
    assert_redirected_to login_url
  end

  test 'should display valid topic when logged in' do
    log_in_here(@user)
    get :topic, params: { topic: 'InQuotes' }
    assert flash.empty?
    assert_response :success
    assert_select 'title', 'J! Scorer - Topic stats'
    assert_includes response.body, 'InQuotes'
    assert_includes response.body, @user.email
  end

  test 'should 404 topic when given a non-existent topic' do
    log_in_here(@user)
    get :topic, params: { topic: 'IAmNotATopic' }
    assert_response :not_found
  end

  test 'should get valid sample topic when not logged in' do
    get :sample_topic, params: { topic: 'Lowbrow' }
    assert flash.empty?
    assert_response :success
    assert_select 'title', 'J! Scorer - Sample topic stats'
    assert_includes response.body, 'Lowbrow'
    assert_includes response.body, @user.email
  end

  test 'should get valid sample topic when logged in' do
    log_in_here(@other_user)
    get :sample_topic, params: { topic: 'Lowbrow' }
    assert flash.empty?
    assert_response :success
    assert_select 'title', 'J! Scorer - Sample topic stats'
    assert_includes response.body, 'Lowbrow'
    assert_includes response.body, @user.email
  end

  test 'should 404 non-existent sample topic' do
    get :sample_topic, params: { topic: 'TrinidadianProfessionalIchthyologists' }
    assert_response :not_found
    log_in_here(@other_user)
    get :sample_topic, params: { topic: 'TrinidadianProfessionalIchthyologists' }
    assert_response :not_found
  end

  test 'shared topic should 404 bad user name' do
    get :shared_topic, params: { user: 'NotAUser', topic: 'General' }
    assert_response :not_found
    log_in_here(@user)
    get :shared_topic, params: { user: 'NotAUser', topic: 'General' }
    assert_response :not_found
  end

  test 'shared topic should 403 for summary-stats-only user' do
    get :shared_topic, params: { user: @user.shared_stats_name,
                                 topic: 'General' }
    assert_response :forbidden
    log_in_here(@other_user)
    get :shared_topic, params: { user: @user.shared_stats_name,
                                 topic: 'General' }
    assert_response :forbidden
  end

  test 'shared topic should 404 on non-existent topic' do
    @user.share_detailed_stats = true
    @user.save
    get :shared_topic, params: { user: @user.shared_stats_name,
                                 topic: 'NotATopic' }
    assert_response :not_found
    log_in_here(@other_user)
    get :shared_topic, params: { user: @user.shared_stats_name,
                                 topic: 'NotATopic' }
    assert_response :not_found
  end

  test 'shared topic should actually work if request is good' do
    @user.share_detailed_stats = true
    @user.save
    get :shared_topic, params: { user: @user.shared_stats_name,
                                 topic: 'Highbrow' }
    assert flash.empty?
    assert_response :success
    assert_select 'title', 'J! Scorer - Shared topic stats'
    assert_includes response.body, 'Highbrow'
    assert_includes response.body, @user.shared_stats_name
    log_in_here(@other_user)
    get :shared_topic, params: { user: @user.shared_stats_name,
                                 topic: 'Highbrow' }
    assert flash.empty?
    assert_response :success
    assert_select 'title', 'J! Scorer - Shared topic stats'
    assert_includes response.body, 'Highbrow'
    assert_includes response.body, @user.shared_stats_name
  end
end
