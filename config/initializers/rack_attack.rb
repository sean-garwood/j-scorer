# frozen_string_literal: true
#
# Minimal Fail2Ban implementation based on what I have seen in the production logs.
#
# Simple example implementation from docs:
# https://raw.githubusercontent.com/rack/rack-attack/refs/heads/main/docs/example_configuration.md
#
# Ban lists are 1:1 with containers (dynos).
class Rack::Attack
  # App uses rails default caching at time of addition (stored in tmp/cache, gone on teardown)
  # If another caching service is added, declare the dependency here, e.g.:
  # Rack::Attack.cache.store = ActiveSupport::Cache::RedisCacheStore.new(url: ENV["REDIS_URL"])

  PROBE_PATHS = %r{
  \.(php|asp|aspx|jsp|cgi)\z |
    /wp-                       |
    /\.env                     |
    /\.git
  }xi

  blocklist("Non-rails, wordpress, secrets") do |req|
    Rack::Attack::Fail2Ban.filter("probe:#{req.ip}", maxretry: 1, findtime: 10.minutes, bantime: 1.hour) do
      PROBE_PATHS.match?(req.path)
    end
  end

  # One game save per 30 seconds per user (falls back to IP when not in a session).
  throttle("save/user", limit: 1, period: 30.seconds) do |req|
    if req.post? && req.path == "/save"
      req.session[:user_id] || req.ip
    end
  end

  # Restore creates one game per entry in the uploaded file.
  throttle("restore/user", limit: 1, period: 30.minutes) do |req|
    if req.post? && req.path == "/restore"
      req.session[:user_id] || req.ip
    end
  end
end
