# Be sure to restart your server when you modify this file.

# Specify a serializer for the signed and encrypted cookie jars.
# Valid options are :json, :marshal, and :hybrid.

# RAILS 7 change:
# The default value for cookies_serializer (:json) has been moved to config.load_defaults("7.0"). The new framework defaults file can be used to upgrade the serializer.
# source: <https://github.com/rails/rails/blob/7-0-stable/railties/CHANGELOG.md#rails-700alpha1-september-15-2021>
Rails.application.config.action_dispatch.cookies_serializer = :json
