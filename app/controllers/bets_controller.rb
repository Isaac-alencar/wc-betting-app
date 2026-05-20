class BetsController < ApplicationController
  before_action :require_login

  def index
    @championship = Championship.where(status: "in_progress").first
    @rounds = @championship&.rounds&.includes(matches: :bets)&.order(:number) || []
    @user_bets = current_user.bets.index_by(&:match_id)
  end

  def create
    match = Match.find(bet_params[:match_id])
    bet = current_user.bets.find_or_initialize_by(match: match)
    bet.assign_attributes(home_goals: bet_params[:home_goals],
                          away_goals: bet_params[:away_goals],
                          amount:     bet_params[:amount])

    if bet.save
      respond_to do |format|
        format.turbo_stream {
          render turbo_stream: turbo_stream.replace(
            "bet_form_#{match.id}",
            partial: "bets/match_bet",
            locals: { match: match, bet: bet }
          )
        }
        format.html { redirect_to bets_path, notice: I18n.t("bets.saved") }
      end
    else
      respond_to do |format|
        format.turbo_stream {
          render turbo_stream: turbo_stream.replace(
            "bet_form_#{match.id}",
            partial: "bets/match_bet",
            locals: { match: match, bet: bet }
          ), status: :unprocessable_entity
        }
        format.html { redirect_to bets_path, alert: I18n.t("bets.error") }
      end
    end
  end

  alias update create

  def history
    @bets = current_user.bets
      .includes(match: { round: :championship })
      .joins(match: :round)
      .where.not(matches: { status: "scheduled" })
      .order("rounds.number, matches.starts_at")
  end

  private

  def bet_params
    params.require(:bet).permit(:match_id, :home_goals, :away_goals, :amount)
  end
end
