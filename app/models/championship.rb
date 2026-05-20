class Championship < ApplicationRecord
  has_many :rounds, dependent: :destroy
  has_many :matches, through: :rounds
  has_many :payments, dependent: :destroy

  validates :name,   presence: true
  validates :season, presence: true

  STATUSES = %w[not_started in_progress finished].freeze
  validates :status, inclusion: { in: STATUSES }

  scope :current, -> { where(status: "in_progress").first || order(:created_at).last }

  def sync!
    Championship::Syncer.new(self).call
  end
end
