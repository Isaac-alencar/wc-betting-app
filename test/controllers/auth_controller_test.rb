require "test_helper"

class AuthControllerTest < ActionDispatch::IntegrationTest
  test "valid token logs in user" do
    get auth_verify_path, params: { token: magic_links(:valid_link).token }
    assert_redirected_to root_path
    assert_equal users(:joao).id, session[:user_id]
  end

  test "expired token redirects with error" do
    get auth_verify_path, params: { token: magic_links(:expired_link).token }
    assert_redirected_to login_path
    assert_equal I18n.t("auth.invalid_token"), flash[:alert]
  end

  test "used token redirects with error" do
    get auth_verify_path, params: { token: magic_links(:used_link).token }
    assert_redirected_to login_path
  end

  test "missing token redirects with error" do
    get auth_verify_path, params: { token: "nonexistent" }
    assert_redirected_to login_path
  end
end
