require "test_helper"

class MarkingAndMailJobsTest < ActiveSupport::TestCase
  setup do
    @company = create_company
    @printer = create_machine(company: @company)
    @customer = create_customer(company: @company)
    @sam = create_team_member
  end

  test "late marking waits two working days and skips weekends and answered requests" do
    friday_morning = Time.zone.parse("2026-12-18 10:00")
    monday_morning = Time.zone.parse("2026-12-21 09:00")
    tuesday_morning = Time.zone.parse("2026-12-22 10:00")

    on_friday = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Friday jam", awaiting_since: friday_morning, created_at: friday_morning
    )
    waiting = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Waiting since yesterday", awaiting_since: 1.day.ago
    )
    answered = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Already answered", status: "answered", awaiting_since: 5.days.ago, answered_at: 4.days.ago
    )

    MarkLateRequestsJob.perform_now(monday_morning)
    assert_nil on_friday.reload.late_at, "Friday to Monday is only one working day"
    assert_nil waiting.reload.late_at
    assert_nil answered.reload.late_at

    MarkLateRequestsJob.perform_now(tuesday_morning)
    assert_not_nil on_friday.reload.late_at
    assert_nil waiting.reload.late_at
    assert_nil answered.reload.late_at
  end

  test "answer mail job records the mail in the outbox table" do
    request_record = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Coffee machine leak", status: "open"
    )
    message = request_record.messages.create!(
      user: @sam, body: "An engineer will visit tomorrow morning.", internal: false, skip_request_update: true
    )

    assert_difference "OutboundEmail.count", 1 do
      AnswerMailJob.perform_now(message)
    end

    email = OutboundEmail.last
    assert_equal @customer.email, email.to
    assert_equal request_record.id, email.request_id
    assert_equal message.id, email.message_id
    assert_includes email.subject, "Coffee machine leak"
    assert_includes email.body, "An engineer will visit tomorrow morning."
    assert_includes email.body, "/requests/#{request_record.id}"
  end
end
