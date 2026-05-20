require "csv"

module Admin
  class PotsController < BaseController
    before_action :set_championship

    def show
      @rows = build_rows
      @total_pot = @rows.sum { |r| r[:amount_owed] }
    end

    def report
      rows = build_rows

      csv = CSV.generate(headers: true) do |c|
        c << ["Nome", "Email", "Total Apostado", "Pago", "Confirmado em"]
        rows.each do |r|
          c << [
            r[:user].name,
            r[:user].email,
            r[:amount_owed].to_s,
            r[:payment]&.paid? ? "Sim" : "Não",
            r[:payment]&.confirmed_at&.strftime("%d/%m/%Y %H:%M") || ""
          ]
        end
      end

      send_data csv, filename: "bolsa-#{Date.today}.csv", type: "text/csv"
    end

    private

    def set_championship
      @championship = Championship.where(status: "in_progress").first ||
                      Championship.order(:created_at).last
    end

    def build_rows
      return [] unless @championship

      payments_map = Payment.where(championship: @championship).index_by(&:user_id)

      User.active.order(:name).map do |user|
        amount_owed = user.bets
          .joins(match: { round: :championship })
          .where(championships: { id: @championship.id })
          .sum(:amount)

        { user: user, payment: payments_map[user.id], amount_owed: amount_owed }
      end
    end
  end
end
