class Payment < ApplicationRecord
  belongs_to :user
  belongs_to :championship

  validates :user_id, uniqueness: { scope: :championship_id }

  def confirm!
    update!(paid: true, confirmed_at: Time.current)
  end

  def amount_owed
    user.bets
        .joins(match: { round: :championship })
        .where(rounds: { championship_id: championship_id })
        .sum(:amount)
  end
end
