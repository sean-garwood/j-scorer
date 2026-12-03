require 'test_helper'
require 'open3'
require 'puma/configuration'

# The suite runs in the test env, so gems and config in other envs
# (web-console, puma.rb) are never loaded. Boot them explicitly.
class BootTest < ActiveSupport::TestCase
  test 'boots in development without deprecation warnings' do
    assert_boots 'development'
  end

  test 'boots in production without deprecation warnings' do
    assert_boots 'production', 'SECRET_KEY_BASE_DUMMY' => '1'
  end

  test 'puma.rb loads' do
    config = Puma::Configuration.new(config_files: [Rails.root.join('config/puma.rb').to_s])
    assert_nothing_raised { config.clamp }
  end

  private

  def assert_boots(env, extra_env = {})
    out, status = Open3.capture2e(
      { 'RAILS_ENV' => env }.merge(extra_env),
      'bin/rails', 'runner', 'puts :booted',
      chdir: Rails.root.to_s
    )
    assert status.success?, out
    assert_includes out, 'booted'
    refute_match(/DEPRECATION WARNING/, out)
  end
end
