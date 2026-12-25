# frozen_string_literal: true

require 'test_helper'
require Rails.root.join('lib/block_insecure_probes')

# force_ssl is off in tests, so build the part of the production stack at issue.
class BlockInsecureProbesTest < ActiveSupport::TestCase
  setup do
    app = ->(_env) { [200, {}, ['app']] }
    stack = BlockInsecureProbes.new(ActionDispatch::SSL.new(app))
    @request = Rack::MockRequest.new(stack)
  end

  test 'plain HTTP probes get an empty 404 instead of a redirect' do
    %w[/config.php /wp-includes/pomo/about.php /assets/script.js.php /.env].each do |path|
      response = @request.get("http://j-scorer.com#{path}")
      assert_equal 404, response.status, path
      assert_empty response.body, path
    end
  end

  test 'other plain HTTP requests are still redirected' do
    response = @request.get('http://j-scorer.com/stats')
    assert_equal 301, response.status
    assert_equal 'https://j-scorer.com/stats', response['location']
  end

  test 'HTTPS probes pass through to be banned by Rack::Attack' do
    assert_equal 200, @request.get('https://j-scorer.com/config.php').status
  end

  test 'probes forwarded as HTTPS by the Heroku router pass through' do
    response = @request.get('http://j-scorer.com/config.php', 'HTTP_X_FORWARDED_PROTO' => 'https')
    assert_equal 200, response.status
  end
end
