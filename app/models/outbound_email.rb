class OutboundEmail < ApplicationRecord
  belongs_to :request, optional: true
  belongs_to :message, optional: true

  validates :to, presence: true
  validates :subject, presence: true
  validates :body, presence: true

  scope :recent_first, -> { order(created_at: :desc, id: :desc) }
end
