require "test_helper"

class BetsControllerTest < ActionDispatch::IntegrationTest
  setup { session_as(users(:joao)) }

  test "GET /bets renders upcoming matches" do
    get bets_path
    assert_response :success
  end

  test "POST /bets creates a bet on upcoming match" do
    match = matches(:upcoming_match)
    assert_difference "Bet.count", 1 do
      post bets_path, params: {
        bet: { match_id: match.id, home_goals: 1, away_goals: 0, amount: "10.00" }
      }
    end
    assert_redirected_to bets_path
  end

  test "POST /bets updates existing bet (upsert)" do
    existing = bets(:joao_upcoming)
    assert_no_difference "Bet.count" do
      post bets_path, params: {
        bet: { match_id: existing.match_id, home_goals: 2, away_goals: 1, amount: "15.00" }
      }
    end
    assert_equal 2, existing.reload.home_goals
  end

  test "POST /bets on started match is rejected" do
    match = matches(:brazil_vs_argentina)
    assert_no_difference "Bet.count" do
      post bets_path, params: {
        bet: { match_id: match.id, home_goals: 1, away_goals: 0, amount: "10.00" }
      }
    end
  end

  test "GET /bets/history shows past bets" do
    get history_bets_path
    assert_response :success
  end

  test "unauthenticated user is redirected to login" do
    delete logout_path
    get bets_path
    assert_redirected_to login_path
  end

  private

  def session_as(user)
    post login_path, params: { session: { name: user.name, email: user.email } }
    token = user.magic_links.order(:created_at).last.token
    get auth_verify_path, params: { token: token }
  end
end
