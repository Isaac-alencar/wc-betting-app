require "test_helper"

module Admin
  class PotsControllerTest < ActionDispatch::IntegrationTest
    setup { session_as(users(:admin)) }

    test "GET /admin/pot shows total pot" do
      get admin_pot_path
      assert_response :success
      assert_match users(:joao).name, response.body
    end

    test "GET /admin/pot/report returns CSV" do
      get report_admin_pot_path
      assert_response :success
      assert_equal "text/csv", response.content_type
    end

    private

    def session_as(user)
      post login_path, params: { session: { name: user.name, email: user.email } }
      token = user.magic_links.order(:created_at).last.token
      get auth_verify_path, params: { token: token }
    end
  end
end
