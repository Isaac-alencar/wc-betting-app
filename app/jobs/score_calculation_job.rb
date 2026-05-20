class ScoreCalculationJob < ApplicationJob
  queue_as :default

  def perform(match_id)
    match = Match.find(match_id)
    match.bets.each(&:calculate_points!)
  end
end
