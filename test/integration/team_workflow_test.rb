require "test_helper"

class TeamWorkflowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @company = create_company
    @printer = create_machine(company: @company)
    @customer = create_customer(company: @company)
    @sam = create_team_member
    @priya = create_team_member(name: "Priya Shah", email: "priya@fernway.example")
  end

  test "team public reply sets the request to answered and clears late" do
    request_record = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Faded printouts", status: "open", awaiting_since: 4.days.ago, late_at: 1.day.ago
    )

    sign_in_as @sam
    assert_enqueued_jobs 1, only: AnswerMailJob do
      post team_request_messages_path(request_record), params: {
        message: { body: "We have sent a replacement toner cartridge.", internal: "0" }
      }
    end

    assert_redirected_to team_request_path(request_record)
    request_record.reload
    assert_equal "answered", request_record.status
    assert_not_nil request_record.answered_at
    assert_nil request_record.awaiting_since
    assert_nil request_record.late_at

    follow_redirect!
    assert_response :success
    assert_includes response.body, "We have sent a replacement toner cartridge."
  end

  test "internal note stays with the team and never reaches the customer" do
    request_record = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Loud grinder", status: "open", awaiting_since: 1.day.ago
    )
    note_text = "Customer sounds frustrated, prioritise this one."

    sign_in_as @sam
    assert_no_enqueued_jobs do
      post team_request_messages_path(request_record), params: {
        message: { body: note_text, internal: "1" }
      }
    end

    assert_redirected_to team_request_path(request_record)
    request_record.reload
    assert_equal "open", request_record.status
    assert_nil request_record.late_at
    assert request_record.messages.last.internal?

    follow_redirect!
    assert_includes response.body, note_text
    assert_includes response.body, "Internal note"
    assert_includes response.body, "Not visible to the customer"

    delete sign_out_path
    sign_in_as @customer
    get request_path(request_record)
    assert_response :success
    assert_not_includes response.body, note_text
    assert_not_includes response.body, "Internal note"
    assert_includes response.body, "Loud grinder"
  end

  test "team full text search finds requests by a word in an answer" do
    toner_request = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Toner streaks on every page", body: "Black streaks down the right side."
    )
    jam_request = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Paper jam on tray 2", body: "Jams every time we print."
    )
    answer = jam_request.messages.create!(
      user: @sam, body: "Please reseat the cyan imaging drum and try again.", internal: false, skip_request_update: true
    )

    sign_in_as @sam
    get team_requests_path(q: "drum")
    assert_response :success
    assert_includes response.body, "Paper jam on tray 2"
    assert_not_includes response.body, "Toner streaks on every page"

    get team_requests_path(q: "toner")
    assert_response :success
    assert_includes response.body, "Toner streaks on every page"
    assert_not_includes response.body, "Paper jam on tray 2"
  end

  test "team filters requests by status, person, machine type and age" do
    coffee = create_machine(company: @company, kind: "coffee_machine", model: "Jura X8", serial: "FW-0004-UK")
    open_printer = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Fresh open printer", assignee: @sam, created_at: 1.hour.ago, awaiting_since: 1.hour.ago
    )
    old_coffee = create_request(
      company: @company, machine: coffee, user: @customer,
      subject: "Old closed coffee", status: "closed", assignee: @priya,
      created_at: 10.days.ago, awaiting_since: nil, answered_at: 9.days.ago
    )

    sign_in_as @sam
    get team_requests_path(status: "open", assignee: @sam.id, machine_type: "printer", age: "under_1d")
    assert_response :success
    assert_includes response.body, "Fresh open printer"
    assert_not_includes response.body, "Old closed coffee"

    get team_requests_path(machine_type: "coffee_machine", age: "over_7d")
    assert_response :success
    assert_includes response.body, "Old closed coffee"
    assert_not_includes response.body, "Fresh open printer"
  end

  test "overview shows open by age and requests answered today" do
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Old waiting printer", awaiting_since: 4.days.ago, created_at: 4.days.ago, late_at: 1.day.ago
    )
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "New waiting printer", awaiting_since: 2.hours.ago, created_at: 2.hours.ago
    )
    2.times do |n|
      create_request(
        company: @company, machine: @printer, user: @customer,
        subject: "Answered today #{n}", status: "answered", awaiting_since: nil,
        answered_at: Time.current, created_at: 1.day.ago
      )
    end
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Already closed", status: "closed", awaiting_since: nil,
      answered_at: 2.days.ago, created_at: 3.days.ago
    )

    sign_in_as @sam
    get team_root_path
    assert_response :success
    assert_select ".stat-value", text: "2", count: 2
    assert_select ".stat-value", text: "1", count: 1
    assert_includes response.body, "Old waiting printer"
    assert_includes response.body, "Answered today 1"
  end

  test "customer page lists recent requests with and without an assignee" do
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Assigned jam", assignee: @sam
    )
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Unassigned jam"
    )

    sign_in_as @sam
    get team_customer_path(@company)
    assert_response :success
    assert_includes response.body, "Assigned jam"
    assert_includes response.body, "handled by Sam Okafor"
    assert_includes response.body, "Unassigned jam"
    assert_includes response.body, "Unassigned"
  end

  test "requests list puts the oldest waiting request first" do
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Older jam", created_at: 5.days.ago, awaiting_since: 5.days.ago
    )
    create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Newer leak", created_at: 1.day.ago, awaiting_since: 1.day.ago
    )

    sign_in_as @sam
    get team_requests_path
    assert_response :success
    assert response.body.index("Older jam") < response.body.index("Newer leak"),
      "expected the oldest waiting request to be listed before newer ones"
  end
end
