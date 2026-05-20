require "test_helper"

class ScoreCalculationJobTest < ActiveJob::TestCase
  test "calculates points for all bets on a finished match" do
    match = matches(:brazil_vs_argentina)
    bet   = bets(:joao_exact)
    bet.update_columns(points: nil)  # reset

    ScoreCalculationJob.perform_now(match.id)

    assert_equal 5, bet.reload.points
  end

  test "sets nil points for cancelled match bets" do
    match = matches(:cancelled_match)
    bet = Bet.create!(
      user_id:    users(:admin).id,
      match_id:   match.id,
      home_goals: 1,
      away_goals: 0,
      amount:     5,
      created_at: Time.current,
      updated_at: Time.current
    )

    ScoreCalculationJob.perform_now(match.id)

    assert_nil bet.reload.points
  end
end
