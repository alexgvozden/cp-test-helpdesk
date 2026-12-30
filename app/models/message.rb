class Message < ApplicationRecord
  belongs_to :request
  belongs_to :user

  attr_accessor :skip_request_update

  validates :body, presence: true, length: { maximum: 10_000 }
  validate :internal_notes_are_team_only

  after_create :apply_to_request, unless: :skip_request_update

  scope :public_only, -> { where(internal: false) }
  scope :internal_only, -> { where(internal: true) }
  scope :chronological, -> { order(:created_at, :id) }

  def from_team?
    user.team?
  end

  def from_customer?
    user.customer?
  end

  private

  def internal_notes_are_team_only
    errors.add(:internal, "notes are for the team only") if internal? && !user&.team?
  end

  def apply_to_request
    if internal?
      true
    elsif user.team?
      request.record_team_answer!(created_at)
      AnswerMailJob.perform_later(self)
    else
      request.record_customer_reply!(created_at)
    end
  end
end
