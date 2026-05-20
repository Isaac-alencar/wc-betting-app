module Admin
  class PaymentsController < BaseController
    def update
      championship = Championship.current
      user = User.find(params[:id])
      payment = Payment.find_or_initialize_by(user: user, championship: championship)
      payment.confirm!
      redirect_to admin_pot_path, notice: I18n.t("admin.payments.confirmed")
    end
  end
end
