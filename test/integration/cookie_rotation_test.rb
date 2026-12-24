require 'test_helper'

# Cookies made under the SHA1 key generator keep working after the switch
# to SHA256; new cookies use SHA256. See config/initializers/cookie_rotator.rb.
class CookieRotationTest < ActionDispatch::IntegrationTest
  SESSION_KEY = '_j-scorer_session'.freeze

  def setup
    @user = users(:dave)
  end

  test 'SHA1 session cookie still authenticates' do
    jar = cookie_jar(OpenSSL::Digest::SHA1)
    jar.encrypted[SESSION_KEY] = {
      value: { 'session_id' => SecureRandom.hex(16), 'user_id' => @user.id,
               'password_fingerprint' => @user.password_fingerprint }
    }
    cookies[SESSION_KEY] = jar[SESSION_KEY]

    get root_path
    assert_equal @user.id, session[:user_id]
    assert_select 'a[href=?]', logout_path
  end

  test 'SHA1 remember-me cookie still authenticates' do
    @user.remember
    jar = cookie_jar(OpenSSL::Digest::SHA1)
    jar.signed[:user_id] = @user.id
    cookies['user_id'] = jar['user_id']
    cookies['remember_token'] = @user.remember_token

    get root_path
    assert_equal @user.id, session[:user_id]
    assert_select 'a[href=?]', logout_path
  end

  test 'new cookies are signed and encrypted with SHA256' do
    log_in_here(@user)
    header = [SESSION_KEY, 'user_id'].map { |k| "#{k}=#{Rack::Utils.escape(cookies[k])}" }.join('; ')

    sha256 = cookie_jar(OpenSSL::Digest::SHA256, header)
    assert_equal @user.id, sha256.encrypted[SESSION_KEY].to_h['user_id']
    assert_equal @user.id, sha256.signed[:user_id]

    sha1 = cookie_jar(OpenSSL::Digest::SHA1, header)
    assert_nil sha1.encrypted[SESSION_KEY]
    assert_nil sha1.signed[:user_id]
  end

  private

  # A cookie jar using the app's secret and salts, a key generator with the
  # given digest, and no rotations.
  def cookie_jar(digest, cookie_header = nil)
    generator = ActiveSupport::KeyGenerator.new(
      Rails.application.secret_key_base, iterations: 1000, hash_digest_class: digest
    )
    env = Rails.application.env_config.merge(
      ActionDispatch::Cookies::GENERATOR_KEY => generator,
      ActionDispatch::Cookies::COOKIES_ROTATIONS => ActiveSupport::Messages::RotationConfiguration.new
    )
    env['HTTP_COOKIE'] = cookie_header if cookie_header
    ActionDispatch::Request.new(env).cookie_jar
  end
end
