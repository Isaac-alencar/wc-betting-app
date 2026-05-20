class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  before_action :set_locale

  helper_method :current_user, :logged_in?

  private

  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def logged_in?
    current_user.present?
  end

  def require_login
    redirect_to login_path, alert: "Faça login para continuar." unless logged_in?
  end

  def require_admin
    redirect_to root_path, alert: "Acesso negado." unless current_user&.admin?
  end

  def set_locale
    I18n.locale = :'pt-BR'
  end
end
