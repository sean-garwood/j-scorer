require 'test_helper'
require 'puma/configuration'

# The production boot check is `bin/rails deploy:check`; it's too slow for every run.
class BootTest < ActiveSupport::TestCase
  test 'all app code loads' do
    assert_nothing_raised { Rails.application.eager_load! }
  end

  test 'puma.rb loads' do
    config = Puma::Configuration.new(config_files: [Rails.root.join('config/puma.rb').to_s])
    assert_nothing_raised { config.clamp }
  end
end
