# frozen_string_literal: true

#
# Minimal Fail2Ban implementation based on what I have seen in the production logs.
#
# Simple example implementation from docs:
# https://raw.githubusercontent.com/rack/rack-attack/refs/heads/main/docs/example_configuration.md
#
# Ban lists are 1:1 with containers (dynos).
class Rack::Attack
  # HACK: cache=tmp/cache, gone on teardown
  # If another caching service is added, declare the dependency here, e.g.:
  # Rack::Attack.cache.store = ActiveSupport::Cache::RedisCacheStore.new(url: ENV["REDIS_URL"])

  PROBE_PATHS = %r{
  \.(php|asp|aspx|jsp|cgi|zip|sql|tar|gz|tgz|bak|7z|rar)\z |
    /wp-                       |
    /\.env                     |
    /\.git
  }xi

  blocklist('Non-rails, wordpress, secrets') do |req|
    Rack::Attack::Fail2Ban.filter("probe:#{req.ip}", maxretry: 1, findtime: 10.minutes, bantime: 1.hour) do
      PROBE_PATHS.match?(req.path)
    end
  end

  # One game save per 30 seconds per user (falls back to IP when not in a session).
  throttle('save/user', limit: 1, period: 30.seconds) do |req|
    req.session[:user_id] || req.ip if req.post? && req.path == '/save'
  end

  # Restore creates one game per entry in the uploaded file.
  throttle('restore/user', limit: 1, period: 30.minutes) do |req|
    req.session[:user_id] || req.ip if req.post? && req.path == '/restore'
  end

  # Job status endpoints are polled once a second; exempt so long jobs don't lock users out.
  JOB_STATUS_PATH = %r{\A/(backup|restore)/[^/]+\z}

  # The last spike was ~1.1k requests in ~2 minutes; people clicking around
  # stay well under 60. Tests set a lower limit in config/environments/test.rb.
  REQ_LIMIT = Rails.configuration.x.rack_attack.req_limit || 60
  throttle('req/ip', limit: REQ_LIMIT, period: 1.minute) do |req|
    req.ip unless req.get? && JOB_STATUS_PATH.match?(req.path)
  end
end
