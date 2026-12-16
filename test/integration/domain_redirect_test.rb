require 'test_helper'

class DomainRedirectTest < ActionDispatch::IntegrationTest
  def setup
    @old_domain = ENV['PROPER_DOMAIN']
    @old_env = Rails.env
    ENV['PROPER_DOMAIN'] = 'j-scorer.com'
    Rails.env = 'production'
  end

  def teardown
    ENV['PROPER_DOMAIN'] = @old_domain
    Rails.env = @old_env
  end

  test 'redirects other hosts to the proper domain' do
    host! 'www.j-scorer.com'
    get '/?x=1'
    assert_response :moved_permanently
    assert_equal 'https://j-scorer.com/?x=1', response.location
  end

  test 'does not redirect the proper domain' do
    host! 'j-scorer.com'
    get '/'
    assert_response :success
  end
end
