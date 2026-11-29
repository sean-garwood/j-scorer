require_relative 'boot'

# Only the frameworks the app uses. Active Storage, Action Cable,
# Action Mailbox and Action Text are left out to shrink the attack surface.
require 'rails'
require 'active_model/railtie'
require 'active_job/railtie'
require 'active_record/railtie'
require 'action_controller/railtie'
require 'action_mailer/railtie'
require 'action_view/railtie'
require 'sprockets/railtie'
require 'rails/test_unit/railtie'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module JScorer
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 5.2

    # This can be updated to 7.0 after Rails 7.0 is fully up and running:
    config.active_support.cache_format_version = 6.1

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration can go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded after loading
    # the framework and any gems in your application.

    # Set Time.zone default to the specified zone and make Active Record auto-convert to this zone.
    config.time_zone = 'Pacific Time (US & Canada)'

    # Enable arrays in database by changing schema format to :sql.
    config.active_record.schema_format = :sql
  end
end
