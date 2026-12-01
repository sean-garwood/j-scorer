# frozen_string_literal: true

require 'test_helper'

class RackAttackTest < ActionDispatch::IntegrationTest
  setup do
    @original_store = Rack::Attack.cache.store
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
  end

  teardown do
    Rack::Attack.cache.store = @original_store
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

  test 'a different ip is not banned' do
    get '/wp-login.php', headers: { 'REMOTE_ADDR' => '203.0.113.1' }
    get root_path, headers: { 'REMOTE_ADDR' => '203.0.113.2' }
    assert_response :success
  end

  test 'normal pages are not blocked' do
    get root_path
    assert_response :success
  end
end
