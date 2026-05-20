require "test_helper"

class MatchTest < ActiveSupport::TestCase
  test "started? is true when starts_at is in the past" do
    match = matches(:brazil_vs_argentina)
    assert match.started?
  end

  test "started? is false for upcoming match" do
    match = matches(:upcoming_match)
    assert_not match.started?
  end

  test "finished? is true for finished status" do
    assert matches(:brazil_vs_argentina).finished?
  end

  test "cancelled? is true for cancelled status" do
    assert matches(:cancelled_match).cancelled?
  end

  test "result returns :home when home team wins" do
    match = matches(:brazil_vs_argentina)
    assert_equal :home, match.result
  end
end
