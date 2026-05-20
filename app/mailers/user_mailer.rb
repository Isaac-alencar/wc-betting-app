class UserMailer < ApplicationMailer
  def magic_link(user, link)
    @user = user
    @magic_link_url = auth_verify_url(token: link.token)
    mail(to: @user.email, subject: "Seu link de acesso ao Bolão da Copa")
  end
end
