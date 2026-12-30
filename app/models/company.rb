class Company < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :machines, dependent: :destroy
  has_many :requests, dependent: :destroy

  validates :name, presence: true

  def open_requests_count
    requests.open.count
  end
end
