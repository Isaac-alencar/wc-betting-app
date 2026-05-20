require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "GET /login renders form" do
    get login_path
    assert_response :success
  end

  test "POST /login with existing email sends magic link" do
    assert_emails 1 do
      post login_path, params: { session: { name: "João", email: "joao@example.com" } }
    end
    assert_redirected_to login_path
  end

  test "POST /login with new email creates user and sends magic link" do
    assert_difference "User.count", 1 do
      assert_emails 1 do
        post login_path, params: { session: { name: "Nova Pessoa", email: "nova@example.com" } }
      end
    end
  end

  test "POST /login with inactive user sends no email" do
    assert_emails 0 do
      post login_path, params: { session: { name: "Inativo", email: "inactive@example.com" } }
    end
    assert_redirected_to login_path
  end

  test "DELETE /logout clears session" do
    delete logout_path
    assert_nil session[:user_id]
  end
end
