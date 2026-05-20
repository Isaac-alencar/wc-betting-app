module Admin
  class UsersController < BaseController
    before_action :set_user, only: [:update]

    def index
      @users = User.order(:name).includes(:payments, :bets)
    end

    def new
      @user = User.new
    end

    def create
      @user = User.new(user_params)
      if @user.save
        magic_link = @user.magic_links.create!(expires_at: 15.minutes.from_now)
        UserMailer.magic_link(@user, magic_link).deliver_later
        redirect_to admin_users_path, notice: I18n.t("admin.users.created")
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      params.dig(:user, :active) == "true" ? @user.activate! : @user.deactivate!
      notice = @user.active? ? I18n.t("admin.users.activated") : I18n.t("admin.users.deactivated")
      redirect_to admin_users_path, notice: notice
    end

    private

    def set_user = @user = User.find(params[:id])
    def user_params = params.require(:user).permit(:name, :email)
  end
end
