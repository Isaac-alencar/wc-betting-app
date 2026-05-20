require "test_helper"

class RankingsControllerTest < ActionDispatch::IntegrationTest
  setup { session_as(users(:joao)) }

  test "GET /rankings renders leaderboard" do
    get rankings_path
    assert_response :success
  end

  test "GET /rankings?round=1 renders per-round leaderboard" do
    get rankings_path, params: { round: rounds(:group_stage_1).number }
    assert_response :success
  end

  private

  def session_as(user)
    post login_path, params: { session: { name: user.name, email: user.email } }
    token = user.magic_links.order(:created_at).last.token
    get auth_verify_path, params: { token: token }
  end
end
