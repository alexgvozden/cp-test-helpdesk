class Request < ApplicationRecord
  STATUSES = %w[open answered closed].freeze
  MAX_FILES = 4
  MAX_FILE_SIZE = 10.megabytes
  ALLOWED_FILE_TYPES = %w[image/png image/jpeg image/gif image/webp application/pdf].freeze
  WORKING_DAYS_TO_ANSWER = 2

  belongs_to :company
  belongs_to :machine
  belongs_to :user
  belongs_to :assignee, class_name: "User", optional: true

  has_many :messages, dependent: :destroy
  has_many_attached :files

  before_validation :set_defaults, on: :create

  validates :subject, presence: true, length: { maximum: 140 }
  validates :body, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :machine_belongs_to_company
  validate :creator_belongs_to_company
  validate :files_are_acceptable

  scope :open, -> { where(status: "open") }
  scope :answered, -> { where(status: "answered") }
  scope :closed, -> { where(status: "closed") }
  scope :late, -> { where.not(late_at: nil).where(status: "open") }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  scope :oldest_waiting_first, -> { order(Arel.sql("COALESCE(requests.awaiting_since, requests.created_at) ASC"), :id) }

  def self.search(query)
    tsquery = prefix_tsquery(query)
    return all if tsquery.nil?

    where(<<~SQL, tsquery, tsquery)
      to_tsvector('english', coalesce(requests.subject, '') || ' ' || coalesce(requests.body, '')) @@ to_tsquery('english', ?)
      OR EXISTS (
        SELECT 1 FROM messages
        WHERE messages.request_id = requests.id
          AND to_tsvector('english', coalesce(messages.body, '')) @@ to_tsquery('english', ?)
      )
    SQL
  end

  def self.prefix_tsquery(query)
    terms = query.to_s.downcase.scan(/[a-z0-9]+/).first(8)
    return nil if terms.empty?
    terms.map { |term| "#{term}:*" }.join(" & ")
  end

  def self.add_working_days(time, days)
    result = time
    added = 0
    while added < days
      result += 1.day
      added += 1 unless result.saturday? || result.sunday?
    end
    result
  end

  def open?
    status == "open"
  end

  def answered?
    status == "answered"
  end

  def closed?
    status == "closed"
  end

  def late?
    open? && late_at.present?
  end

  def status_label
    status.humanize.downcase
  end

  def waiting_since
    awaiting_since || created_at
  end

  def answer_deadline
    self.class.add_working_days(waiting_since, WORKING_DAYS_TO_ANSWER)
  end

  def overdue?(now = Time.current)
    open? && (late_at.present? || answer_deadline <= now)
  end

  def waiting_days(now = Time.current)
    ((now - waiting_since) / 1.day).floor
  end

  def mark_late!(now = Time.current)
    update!(late_at: now) if open? && late_at.nil?
  end

  def record_team_answer!(at = Time.current)
    update!(status: "answered", answered_at: at, awaiting_since: nil, late_at: nil)
  end

  def record_customer_reply!(at = Time.current)
    update!(status: "open", awaiting_since: at, late_at: nil, answered_at: nil)
  end

  def reopen!(at = Time.current)
    update!(status: "open", awaiting_since: at, late_at: nil, answered_at: nil)
  end

  def change_status!(new_status, at = Time.current)
    case new_status.to_s
    when "open"
      update!(status: "open", awaiting_since: awaiting_since || at, late_at: nil)
    when "answered"
      update!(status: "answered", answered_at: at, awaiting_since: nil, late_at: nil)
    when "closed"
      update!(status: "closed", awaiting_since: nil, late_at: nil)
    else
      raise ArgumentError, "Unknown status #{new_status.inspect}"
    end
  end

  private

  def set_defaults
    self.status = "open" if status.blank?
    self.awaiting_since ||= Time.current if status == "open"
  end

  def machine_belongs_to_company
    return if machine.nil? || company_id.nil?
    errors.add(:machine, "does not belong to your company") if machine.company_id != company_id
  end

  def creator_belongs_to_company
    return if user.nil? || company_id.nil?
    errors.add(:user, "does not belong to this company") if user.company_id != company_id
  end

  def files_are_acceptable
    blobs = pending_file_blobs + files.attachments.map(&:blob)

    errors.add(:files, "can include at most #{MAX_FILES} files") if blobs.size > MAX_FILES

    blobs.each do |blob|
      errors.add(:files, "#{blob.filename} is larger than 10 MB") if blob.byte_size.to_i > MAX_FILE_SIZE
      unless ALLOWED_FILE_TYPES.include?(blob.content_type.to_s)
        errors.add(:files, "#{blob.filename} must be a picture or a PDF")
      end
    end
  end

  def pending_file_blobs
    change = attachment_changes["files"]
    change ? change.blobs : []
  end
end
