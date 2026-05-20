class HomeController < ApplicationController
  before_action :require_login

  def index
    @championship = Championship.where(status: "in_progress").first
    @payment = current_user.payments.find_by(championship: @championship) if @championship
    @ranking_position = ranking_position
    @user_points = current_user.bets.where.not(points: nil).sum(:points)
    @upcoming_matches = @championship&.matches&.upcoming&.limit(3) || []
  end

  private

  def ranking_position
    return nil unless @championship

    scores = @championship.matches
      .joins(:bets)
      .where.not(bets: { points: nil })
      .group("bets.user_id")
      .sum("bets.points")

    sorted = scores.sort_by { |_, pts| -pts }
    idx = sorted.index { |uid, _| uid == current_user.id }
    idx ? idx + 1 : nil
  end
end
