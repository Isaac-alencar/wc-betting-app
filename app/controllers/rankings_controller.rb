class RankingsController < ApplicationController
  before_action :require_login

  def index
    @championship = Championship.where(status: "in_progress").first
    @round_number = params[:round]&.to_i
    @rounds       = @championship&.rounds&.order(:number) || []
    @ranking      = build_ranking
  end

  private

  def build_ranking
    return [] unless @championship

    scope = Bet.joins(match: { round: :championship })
               .where(championships: { id: @championship.id })
               .where.not(bets: { points: nil })

    if @round_number.present?
      scope = scope.where(rounds: { number: @round_number })
    end

    rows = scope.group(:user_id)
                .select(
                  "bets.user_id",
                  "SUM(bets.points) AS total_points",
                  "SUM(CASE WHEN bets.points = 5 THEN 1 ELSE 0 END) AS exact_count",
                  "MIN(bets.created_at) AS first_bet_at",
                  "COUNT(bets.id) AS bet_count"
                )
                .order("total_points DESC, exact_count DESC, first_bet_at ASC")

    user_ids  = rows.map(&:user_id)
    users_map = User.where(id: user_ids).index_by(&:id)

    rows.map.with_index(1) do |row, position|
      user       = users_map[row.user_id]
      max_points = row.bet_count.to_i * 5
      win_rate   = max_points > 0 ? (row.total_points.to_f / max_points * 100).round(1) : 0.0
      {
        position:     position,
        user:         user,
        total_points: row.total_points.to_i,
        exact_count:  row.exact_count.to_i,
        win_rate:     win_rate
      }
    end
  end
end
