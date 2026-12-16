# Rotate SHA1 cookies safely
# https://guides.rubyonrails.org/v7.0/upgrading_ruby_on_rails.html#key-generator-digest-class-changing-to-use-sha256
Rails.application.config.after_initialize do
  dispatch = Rails.application.config.action_dispatch
  key_generator = ActiveSupport::KeyGenerator.new(
    Rails.application.secret_key_base, iterations: 1000, hash_digest_class: OpenSSL::Digest::SHA1
  )
  key_len = ActiveSupport::MessageEncryptor.key_len

  dispatch.cookies_rotations.tap do |cookies|
    cookies.rotate :encrypted, key_generator.generate_key(dispatch.authenticated_encrypted_cookie_salt, key_len)
    cookies.rotate :signed, key_generator.generate_key(dispatch.signed_cookie_salt)
  end
end
