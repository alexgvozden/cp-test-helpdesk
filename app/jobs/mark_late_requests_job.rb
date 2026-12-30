class MarkLateRequestsJob < ApplicationJob
  queue_as :default

  def perform(now = Time.current)
    Request.open.where(late_at: nil).find_each do |request|
      request.mark_late!(now) if request.answer_deadline <= now
    end
  end
end
