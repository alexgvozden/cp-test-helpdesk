class HelpArticle < ApplicationRecord
  validates :title, presence: true
  validates :body, presence: true

  scope :published, -> { where(published: true) }
  scope :ordered, -> { order(:category, :title) }

  def self.search(query)
    tsquery = Request.prefix_tsquery(query)
    return published if tsquery.nil?

    published.where(
      "to_tsvector('english', coalesce(title, '') || ' ' || coalesce(summary, '') || ' ' || coalesce(body, '')) @@ to_tsquery('english', ?)",
      tsquery
    )
  end
end
