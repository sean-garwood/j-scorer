require 'test_helper'

# ActiveRecord::Base copies config.active_record when it loads. An initializer
# that loads it early freezes in whatever config was set by then, so later
# settings (e.g. new_framework_defaults_*.rb) are silently ignored.
class FrameworkDefaultsTest < ActiveSupport::TestCase
  test 'active record base reflects every config.active_record setting' do
    Rails.application.config.active_record.each do |key, value|
      next if key == :encryption
      next if ActiveRecord.respond_to?("#{key}=") # set on the module, after init
      next unless ActiveRecord::Base.respond_to?(key)

      assert_equal value, ActiveRecord::Base.public_send(key), "config.active_record.#{key}"
    end
  end
end
