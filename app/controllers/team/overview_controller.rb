class Team::OverviewController < Team::BaseController
  def show
    @now = Time.current
    open_scope = Request.open.includes(:company, :machine, :assignee)

    @open_count = open_scope.count
    @late_count = open_scope.where.not(late_at: nil).count
    @answered_today = Request.answered
      .where(answered_at: @now.beginning_of_day..@now.end_of_day)
      .includes(:company, :machine, :assignee)
      .order(answered_at: :desc)
    @answered_today_count = @answered_today.length

    @age_buckets = [
      [ "Under 1 day", open_scope.where("COALESCE(awaiting_since, created_at) > ?", 1.day.ago(@now)).count ],
      [ "1–2 days", open_scope.where("COALESCE(awaiting_since, created_at) BETWEEN ? AND ?", 2.days.ago(@now), 1.day.ago(@now)).count ],
      [ "3–7 days", open_scope.where("COALESCE(awaiting_since, created_at) BETWEEN ? AND ?", 7.days.ago(@now), 2.days.ago(@now)).count ],
      [ "Over 7 days", open_scope.where("COALESCE(awaiting_since, created_at) < ?", 7.days.ago(@now)).count ]
    ]
    @oldest_open = open_scope.oldest_waiting_first.limit(8)
  end
end
