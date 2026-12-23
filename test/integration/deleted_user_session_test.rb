require 'test_helper'

class DeletedUserSessionTest < ActionDispatch::IntegrationTest
  def setup
    user = users(:dave)
    log_in_here(user)
    user.destroy
  end

  test 'pages treat a deleted user as logged out' do
    get root_path
    assert_response :success
    assert_not logged_in_here?
  end

  test 'save treats a deleted user as logged out' do
    post save_path, params: { game: { show_date: TEST_SHOW_DATE } }, xhr: true
    assert_response :unauthorized
  end
end
