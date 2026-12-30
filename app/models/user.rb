class User < ApplicationRecord
  ROLES = %w[customer team].freeze

  belongs_to :company, optional: true
  has_many :requests, dependent: :destroy
  has_many :assigned_requests, class_name: "Request", foreign_key: :assignee_id, dependent: :nullify
  has_many :messages, dependent: :destroy

  has_secure_password

  before_validation :normalise_email

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }
  validate :company_presence_for_customers

  scope :team, -> { where(role: "team") }
  scope :customers, -> { where(role: "customer") }

  def team?
    role == "team"
  end

  def customer?
    role == "customer"
  end

  def first_name
    name.to_s.split.first
  end

  private

  def normalise_email
    self.email = email.to_s.strip.downcase
  end

  def company_presence_for_customers
    errors.add(:company, "is required for customers") if customer? && company.nil?
  end
end
