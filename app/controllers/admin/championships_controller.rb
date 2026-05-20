module Admin
  class ChampionshipsController < BaseController
    before_action :set_championship, only: [:edit, :update, :sync]

    def index
      @championships = Championship.order(created_at: :desc)
    end

    def new
      @championship = Championship.new
    end

    def create
      @championship = Championship.new(championship_params)
      if @championship.save
        redirect_to admin_championships_path, notice: I18n.t("admin.championships.created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit; end

    def update
      if @championship.update(championship_params)
        redirect_to admin_championships_path, notice: I18n.t("admin.championships.updated")
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def sync
      MatchSyncJob.perform_later(@championship.id)
      redirect_to admin_championships_path, notice: I18n.t("admin.championships.synced")
    end

    private

    def set_championship
      @championship = Championship.find(params[:id])
    end

    def championship_params
      params.require(:championship).permit(:name, :season, :api_id, :status)
    end
  end
end
