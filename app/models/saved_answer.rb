class SavedAnswer < ApplicationRecord
  validates :title, presence: true
  validates :body, presence: true

  scope :ordered, -> { order(:category, :title) }
end
