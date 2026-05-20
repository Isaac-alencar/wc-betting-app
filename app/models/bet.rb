class Bet < ApplicationRecord
  belongs_to :user
  belongs_to :match

  validates :home_goals, :away_goals, presence: true,
    numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :amount, presence: true,
    numericality: { greater_than: 0 }
  validates :user_id, uniqueness: { scope: :match_id }

  validate :match_not_started

  def calculate_points!
    if match.cancelled?
      update_columns(points: nil, updated_at: Time.current)
    elsif match.home_goals.nil? || match.away_goals.nil?
      # result not yet available — no-op
    else
      update_columns(points: computed_points, updated_at: Time.current)
    end
  end

  def points_label
    case points
    when 5    then :exact
    when 3    then :result
    when 1    then :partial
    when 0    then :wrong
    when nil  then match.cancelled? ? :cancelled : :pending
    end
  end

  private

  def computed_points
    if exact_score?        then 5
    elsif correct_result?  then 3
    elsif partial_correct? then 1
    else 0
    end
  end

  def exact_score?
    home_goals == match.home_goals && away_goals == match.away_goals
  end

  def correct_result?
    predicted_result == match.result
  end

  def partial_correct?
    home_goals == match.home_goals || away_goals == match.away_goals
  end

  def predicted_result
    if home_goals > away_goals then :home
    elsif away_goals > home_goals then :away
    else :draw
    end
  end

  def match_not_started
    errors.add(:base, :match_started) if match&.started?
  end
end
