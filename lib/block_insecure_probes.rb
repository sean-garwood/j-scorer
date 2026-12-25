# frozen_string_literal: true

# Answers probes sent over plain HTTP with an empty 404. Without this,
# ActionDispatch::SSL redirects them before Rack::Attack can see them.
# HTTPS probes pass through, so that Rack::Attack can ban the sender.
class BlockInsecureProbes
  PATHS = %r{
    \.(php|asp|aspx|jsp|cgi|zip|sql|tar|gz|tgz|bak|7z|rar)\z |
    /wp-                       |
    /\.env                     |
    /\.git
  }xi

  def initialize(app)
    @app = app
  end

  def call(env)
    request = Rack::Request.new(env)
    return [404, {}, []] if !request.ssl? && PATHS.match?(request.path)

    @app.call(env)
  end
end
