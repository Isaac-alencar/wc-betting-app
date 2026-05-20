class MagicLink < ApplicationRecord
  belongs_to :user

  has_secure_token :token

  validates :expires_at, presence: true

  scope :valid, -> { where(used_at: nil).where("expires_at > ?", Time.current) }

  def valid_for_auth?
    used_at.nil? && expires_at > Time.current
  end

  def consume!
    update!(used_at: Time.current)
  end
end
