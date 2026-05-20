require "test_helper"

class BetTest < ActiveSupport::TestCase
  test "exact score gives 5 points" do
    bet = bets(:joao_exact)
    # match: brasil 2x1 argentina, bet: 2x1
    bet.calculate_points!
    assert_equal 5, bet.reload.points
  end

  test "correct result gives 3 points" do
    bet = Bet.new(
      user: users(:admin),
      match: matches(:brazil_vs_argentina),
      home_goals: 3,
      away_goals: 0,
      amount: 10
    )
    bet.save!(validate: false)
    bet.calculate_points!
    assert_equal 3, bet.reload.points
  end

  test "partial correct gives 1 point" do
    bet = Bet.new(
      user: users(:inactive),
      match: matches(:brazil_vs_argentina),
      home_goals: 2,
      away_goals: 2,
      amount: 10
    )
    bet.save!(validate: false)
    bet.calculate_points!
    assert_equal 1, bet.reload.points
  end

  test "wrong gives 0 points" do
    bet = Bet.new(
      user: users(:inactive),
      match: matches(:brazil_vs_argentina),
      home_goals: 0,
      away_goals: 3,
      amount: 10
    )
    bet.save!(validate: false)
    bet.calculate_points!
    assert_equal 0, bet.reload.points
  end

  test "cancelled match sets points to nil" do
    bet = Bet.new(
      user: users(:joao),
      match: matches(:cancelled_match),
      home_goals: 1,
      away_goals: 0,
      amount: 10
    )
    bet.save!(validate: false)
    bet.calculate_points!
    assert_nil bet.reload.points
  end

  test "cannot place bet after match starts" do
    match = matches(:brazil_vs_argentina)
    bet = Bet.new(user: users(:joao), match: match, home_goals: 1, away_goals: 0, amount: 5)
    assert_not bet.valid?
  end

  test "cannot duplicate bet on same match" do
    existing = bets(:joao_exact)
    duplicate = Bet.new(user: existing.user, match: existing.match, home_goals: 0, away_goals: 0, amount: 5)
    assert_not duplicate.valid?
  end

  test "amount must be positive" do
    match = matches(:upcoming_match)
    bet = Bet.new(user: users(:admin), match: match, home_goals: 1, away_goals: 0, amount: 0)
    assert_not bet.valid?
  end

  test "goals must be non-negative integers" do
    match = matches(:upcoming_match)
    bet = Bet.new(user: users(:admin), match: match, home_goals: -1, away_goals: 0, amount: 5)
    assert_not bet.valid?
  end
end
