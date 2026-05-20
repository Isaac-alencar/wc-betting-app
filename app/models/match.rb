class Match < ApplicationRecord
  belongs_to :round
  has_one :championship, through: :round
  has_many :bets, dependent: :destroy

  validates :home_team, :away_team, :starts_at, presence: true

  STATUSES = %w[scheduled finished cancelled postponed].freeze
  validates :status, inclusion: { in: STATUSES }

  scope :upcoming, -> { where(status: "scheduled").where("matches.starts_at > ?", Time.current).order("matches.starts_at") }
  scope :finished,  -> { where(status: "finished") }

  def started?
    starts_at <= Time.current
  end

  def finished?
    status == "finished"
  end

  def cancelled?
    status == "cancelled"
  end

  def postponed?
    status == "postponed"
  end

  def result
    return nil unless home_goals && away_goals
    if home_goals > away_goals then :home
    elsif away_goals > home_goals then :away
    else :draw
    end
  end

  def record_result!(home:, away:)
    update!(home_goals: home, away_goals: away, status: "finished")
    ScoreCalculationJob.perform_later(id)
  end
end
