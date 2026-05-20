require "test_helper"

module Admin
  class MatchesControllerTest < ActionDispatch::IntegrationTest
    setup { session_as(users(:admin)) }

    test "GET /admin/matches renders list" do
      get admin_matches_path
      assert_response :success
      assert_match matches(:brazil_vs_argentina).home_team, response.body
    end

    test "PATCH /admin/matches/:id records result and enqueues scoring" do
      match = matches(:upcoming_match)
      assert_enqueued_with(job: ScoreCalculationJob) do
        patch admin_match_path(match), params: {
          match: { home_goals: 2, away_goals: 1 }
        }
      end
      assert_equal "finished", match.reload.status
      assert_redirected_to admin_matches_path
    end

    private

    def session_as(user)
      post login_path, params: { session: { name: user.name, email: user.email } }
      token = user.magic_links.order(:created_at).last.token
      get auth_verify_path, params: { token: token }
    end
  end
end
