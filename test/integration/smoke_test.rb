require "test_helper"

class SmokeTest < ActionDispatch::IntegrationTest
  # Full happy-path walkthrough: regular user flow + admin flow
  test "regular user can log in, view bets and rankings" do
    session_as(users(:joao))

    get root_path
    assert_response :success

    get bets_path
    assert_response :success

    get history_bets_path
    assert_response :success

    get rankings_path
    assert_response :success
  end

  test "inactive user cannot log in" do
    session_as(users(:inactive))
    # Magic link is never sent for inactive users, so no token exists
    get root_path
    assert_redirected_to login_path
  end

  test "admin can access all admin sections" do
    session_as(users(:admin))

    get admin_root_path
    assert_response :success

    get admin_championships_path
    assert_response :success

    get admin_matches_path
    assert_response :success

    get admin_users_path
    assert_response :success

    get admin_pot_path
    assert_response :success
  end

  test "non-admin is blocked from admin area" do
    session_as(users(:joao))

    get admin_championships_path
    assert_redirected_to root_path
  end

  test "unauthenticated user is redirected to login" do
    get root_path
    assert_redirected_to login_path
  end

  private

  def session_as(user)
    post login_path, params: { session: { name: user.name, email: user.email } }
    link = user.magic_links.order(:created_at).last
    return unless link
    get auth_verify_path, params: { token: link.token }
  end
end
