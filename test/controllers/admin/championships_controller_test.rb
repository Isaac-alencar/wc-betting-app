require "test_helper"

module Admin
  class ChampionshipsControllerTest < ActionDispatch::IntegrationTest
    setup { session_as(users(:admin)) }

    test "GET /admin/championships renders list" do
      get admin_championships_path
      assert_response :success
    end

    test "POST /admin/championships creates a championship" do
      assert_difference "Championship.count", 1 do
        post admin_championships_path, params: {
          championship: { name: "Copa do Mundo", season: "2026", api_id: "WC2026" }
        }
      end
      assert_redirected_to admin_championships_path
    end

    test "POST /admin/championships/:id/sync enqueues MatchSyncJob" do
      champ = championships(:world_cup_2026)
      assert_enqueued_with(job: MatchSyncJob) do
        post sync_admin_championship_path(champ)
      end
      assert_redirected_to admin_championships_path
    end

    test "non-admin is redirected" do
      session_as(users(:joao))
      get admin_championships_path
      assert_redirected_to root_path
    end

    private

    def session_as(user)
      post login_path, params: { session: { name: user.name, email: user.email } }
      token = user.magic_links.order(:created_at).last.token
      get auth_verify_path, params: { token: token }
    end
  end
end
