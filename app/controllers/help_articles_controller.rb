class HelpArticlesController < ApplicationController
  def index
    @query = params[:q].to_s.strip
    @articles = HelpArticle.search(@query).ordered
    @categories = HelpArticle.published.distinct.order(:category).pluck(:category)
  end

  def show
    @article = HelpArticle.published.find(params[:id])
    @related = HelpArticle.published.where(category: @article.category).where.not(id: @article.id).ordered.limit(3)
  end
end
