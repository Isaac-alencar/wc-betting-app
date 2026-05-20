class AuthController < ApplicationController
  def verify
    link = MagicLink.find_by(token: params[:token])

    if link&.valid_for_auth?
      link.consume!
      session[:user_id] = link.user_id
      redirect_to root_path
    else
      redirect_to login_path, alert: I18n.t("auth.invalid_token")
    end
  end
end
