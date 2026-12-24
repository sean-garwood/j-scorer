# frozen_string_literal: true

require 'test_helper'

class RackAttackTest < ActionDispatch::IntegrationTest
  REQ_LIMIT = 3

  setup do
    # Throttles count per clock window, so a window ending mid-test resets them.
    freeze_time

    @original_store = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

    @req_throttle = Rack::Attack.throttles['req/ip']
    Rack::Attack.throttle('req/ip', limit: REQ_LIMIT, period: @req_throttle.period, &@req_throttle.block)
  end

  teardown do
    Rack::Attack.cache.store = @original_store
    Rack::Attack.throttles['req/ip'] = @req_throttle
  end

  test 'probe path is blocked' do
    get '/wp-login.php'
    assert_response :forbidden
  end

  test 'probing bans the ip from normal pages' do
    get '/wp-login.php'
    get root_path
    assert_response :forbidden
  end

  test 'archive probe paths are blocked' do
    %w[/backup.zip /db.sql /site.tar.gz /old.bak].each do |path|
      Rack::Attack.cache.store.clear
      get path
      assert_response :forbidden, path
    end
  end

  test 'archive probe bans the ip from normal pages' do
    get '/backup.zip'
    get root_path
    assert_response :forbidden
  end

  test 'a different ip is not banned' do
    get '/wp-login.php', headers: { 'REMOTE_ADDR' => '203.0.113.1' }
    get root_path, headers: { 'REMOTE_ADDR' => '203.0.113.2' }
    assert_response :success
  end

  test 'second save within 30 seconds is throttled' do
    post '/save'
    assert_not_equal 429, response.status
    post '/save'
    assert_response :too_many_requests
  end

  test 'throttling save does not affect other paths' do
    post '/save'
    post '/save'
    get root_path
    assert_response :success
  end

  test 'second restore within 30 minutes is throttled' do
    post '/restore'
    assert_not_equal 429, response.status
    post '/restore'
    assert_response :too_many_requests
  end

  test 'normal pages are not blocked' do
    get root_path
    assert_response :success
  end

  test 'throttles rapid requests' do
    REQ_LIMIT.times { get root_path }
    assert_response :success
    get root_path
    assert_response :too_many_requests
  end

  test 'job status polling is not throttled' do
    (REQ_LIMIT + 1).times { get '/backup/some-job-id', xhr: true }
    assert_not_equal 429, response.status
  end

  test 'backup download still counts toward the limit' do
    REQ_LIMIT.times { get root_path }
    get '/backup/some-job-id/download'
    assert_response :too_many_requests
  end
end
