# TODO: set up alerts in production log when we get H12
# https://devcenter.heroku.com/articles/h12-request-timeout-in-ruby-mri
Rack::Timeout::Logger.logger =
  Rails.logger.dup.tap { |l| l.level = Logger::WARN }
