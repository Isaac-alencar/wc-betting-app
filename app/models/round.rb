class Round < ApplicationRecord
  belongs_to :championship
  has_many :matches, dependent: :destroy

  validates :number, presence: true,
                     numericality: { only_integer: true, greater_than: 0 },
                     uniqueness: { scope: :championship_id }
end
