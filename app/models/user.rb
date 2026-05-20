class User < ApplicationRecord
  has_many :magic_links, dependent: :destroy
  has_many :bets, dependent: :destroy
  has_many :payments, dependent: :destroy

  validates :name,  presence: true
  validates :email, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }

  normalizes :email, with: -> { _1.strip.downcase }

  scope :active, -> { where(active: true) }

  def request_magic_link!
    magic_links.create!(expires_at: 15.minutes.from_now)
  end
end
