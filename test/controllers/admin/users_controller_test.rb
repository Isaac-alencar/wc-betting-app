require "test_helper"

module Admin
  class UsersControllerTest < ActionDispatch::IntegrationTest
    setup { session_as(users(:admin)) }

    test "GET /admin/users renders list" do
      get admin_users_path
      assert_response :success
      assert_match users(:joao).name, response.body
    end

    test "POST /admin/users creates user and sends magic link email" do
      assert_difference "User.count", 1 do
        assert_emails 1 do
          post admin_users_path, params: {
            user: { name: "Novo User", email: "novo@example.com" }
          }
        end
      end
      assert_redirected_to admin_users_path
    end

    test "PATCH /admin/users/:id toggles active status" do
      user = users(:joao)
      patch admin_user_path(user), params: { user: { active: "false" } }
      assert_equal false, user.reload.active
      assert_redirected_to admin_users_path
    end

    private

    def session_as(user)
      post login_path, params: { session: { name: user.name, email: user.email } }
      token = user.magic_links.order(:created_at).last.token
      get auth_verify_path, params: { token: token }
    end
  end
end
