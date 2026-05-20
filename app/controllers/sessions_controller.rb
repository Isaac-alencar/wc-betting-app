class SessionsController < ApplicationController
  def new
  end

  def create
    email = params.dig(:session, :email).to_s.strip.downcase
    name  = params.dig(:session, :name).to_s.strip

    user = User.find_by(email: email)
    user = User.create!(name: name, email: email) if user.nil?

    if user.active?
      link = user.magic_links.create!(expires_at: 15.minutes.from_now)

      if Rails.env.development?
        return redirect_to auth_verify_path(token: link.token)
      end

      UserMailer.magic_link(user, link).deliver_later
    end

    redirect_to login_path, notice: I18n.t("sessions.new.sent")
  end

  def destroy
    session.delete(:user_id)
    redirect_to login_path, notice: I18n.t("sessions.destroyed")
  end
end
