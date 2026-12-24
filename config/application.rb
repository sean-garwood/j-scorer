require_relative 'boot'

# Active Storage, Action Cable, Action Mailbox and Action Text are unused.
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
    # Initialize configuration defaults for inherited Rails version.
    config.load_defaults 7.0

    # Rails 7.2 defaults, set one by one: `load_defaults 7.2` would also
    # enable the 7.1 defaults, which have not been reviewed.
    config.active_job.enqueue_after_transaction_commit = :default
    config.active_record.postgresql_adapter_decode_dates = true
    config.active_record.validate_migration_timestamps = true

    # Off until memory and latency are measured:
    # https://github.com/sean-garwood/j-scorer/issues/129
    config.yjit = false

    # 7.2's active_storage.web_image_content_types is not set: Active Storage
    # is not loaded (see the requires above).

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
