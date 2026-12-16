require 'test_helper'

# Settings in new_framework_defaults_*.rb only apply if they are set before
# ActiveRecord::Base loads.
class FrameworkDefaultsTest < ActiveSupport::TestCase
  test 'active record 7.0 defaults take effect' do
    assert ActiveRecord::Base.automatic_scope_inversing
    assert_not ActiveRecord::Base.partial_inserts
  end
end
