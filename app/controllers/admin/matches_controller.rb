module Admin
  class MatchesController < BaseController
    before_action :set_match, only: [:edit, :update]

    def index
      @championship = Championship.order(:created_at).last
      @rounds = @championship&.rounds&.includes(:matches)&.order(:number) || []
    end

    def edit; end

    def update
      @match.record_result!(
        home: match_params[:home_goals].to_i,
        away: match_params[:away_goals].to_i
      )
      redirect_to admin_matches_path, notice: I18n.t("admin.matches.updated")
    rescue ActiveRecord::RecordInvalid
      flash.now[:alert] = I18n.t("admin.matches.invalid_result")
      render :edit, status: :unprocessable_entity
    end

    private

    def set_match
      @match = Match.find(params[:id])
    end

    def match_params
      params.require(:match).permit(:home_goals, :away_goals)
    end
  end
end
