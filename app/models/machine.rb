class Machine < ApplicationRecord
  KINDS = %w[printer coffee_machine].freeze

  belongs_to :company
  has_many :requests, dependent: :destroy

  validates :kind, inclusion: { in: KINDS }
  validates :model, presence: true
  validates :serial, presence: true, uniqueness: true

  scope :printers, -> { where(kind: "printer") }
  scope :coffee_machines, -> { where(kind: "coffee_machine") }

  def kind_label
    kind == "coffee_machine" ? "Coffee machine" : "Printer"
  end

  def label
    [ model, location.presence && "at #{location}" ].compact.join(" ")
  end

  def illustration
    kind == "coffee_machine" ? "coffee-machine.svg" : "printer-desk.svg"
  end
end
