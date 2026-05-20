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
        home: params[:match][:home_goals].to_i,
        away: params[:match][:away_goals].to_i
      )
      redirect_to admin_matches_path, notice: I18n.t("admin.matches.updated")
    end

    private

    def set_match
      @match = Match.find(params[:id])
    end
  end
end
