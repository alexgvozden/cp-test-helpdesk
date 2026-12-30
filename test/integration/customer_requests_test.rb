require "test_helper"

class CustomerRequestsTest < ActionDispatch::IntegrationTest
  setup do
    @company = create_company
    @printer = create_machine(company: @company)
    @customer = create_customer(company: @company)
  end

  test "customer signs in and sends a request with a picture" do
    sign_in_as @customer

    get new_request_path
    assert_response :success

    post requests_path, params: {
      request: {
        machine_id: @printer.id,
        subject: "Printer jams on tray 2",
        body: "Every job stops half way through.",
        files: [ upload_png(filename: "jam.png") ]
      }
    }

    request_record = Request.last
    assert_redirected_to request_path(request_record)
    assert_equal @company.id, request_record.company_id
    assert_equal "open", request_record.status
    assert_equal 1, request_record.files.count
    assert_equal "jam.png", request_record.files.first.filename.to_s

    follow_redirect!
    assert_response :success
    assert_includes response.body, "Printer jams on tray 2"
    assert_includes response.body, "jam.png"

    get requests_path
    assert_response :success
    assert_includes response.body, "Printer jams on tray 2"
  end

  test "customer cannot open another company's request by a guessed address" do
    other_company = create_company(name: "Harbour View Dental")
    other_machine = create_machine(company: other_company, serial: "FW-0002-UK")
    other_customer = create_customer(company: other_company, name: "Aisha Khan", email: "aisha@harbourviewdental.example")
    other_request = create_request(company: other_company, machine: other_machine, user: other_customer, subject: "Leaking machine")

    sign_in_as @customer

    get request_path(other_request)
    assert_response :not_found
    assert_not_includes response.body, "Leaking machine"

    get requests_path
    assert_response :success
    assert_not_includes response.body, "Leaking machine"
  end

  test "customer cannot download another company's file by a guessed address" do
    other_company = create_company(name: "Harbour View Dental")
    other_machine = create_machine(company: other_company, serial: "FW-0003-UK")
    other_customer = create_customer(company: other_company, name: "Aisha Khan", email: "aisha@harbourviewdental.example")
    other_request = create_request(company: other_company, machine: other_machine, user: other_customer, subject: "Leaking machine")
    other_request.files.attach(io: StringIO.new(png_bytes), filename: "other.png", content_type: "image/png")
    other_attachment = other_request.files.first

    own_request = create_request(company: @company, machine: @printer, user: @customer, subject: "My jam")
    own_request.files.attach(io: StringIO.new(png_bytes), filename: "mine.png", content_type: "image/png")
    own_attachment = own_request.files.first

    sign_in_as @customer

    get request_attachment_path(other_request, other_attachment)
    assert_response :not_found

    get request_attachment_path(own_request, own_attachment)
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "customer reply moves an answered request back to open" do
    answered_at = 2.hours.ago
    request_record = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Toner streaks", status: "answered", awaiting_since: nil, answered_at: answered_at
    )

    sign_in_as @customer
    post request_messages_path(request_record), params: { message: { body: "The streaks are back this morning." } }

    assert_redirected_to request_path(request_record)
    request_record.reload
    assert_equal "open", request_record.status
    assert_nil request_record.answered_at
    assert_not_nil request_record.awaiting_since
    assert_equal "The streaks are back this morning.", request_record.messages.last.body
  end

  test "customer reopens a closed request" do
    request_record = create_request(
      company: @company, machine: @printer, user: @customer,
      subject: "Coffee machine leak", status: "closed", awaiting_since: nil, answered_at: 3.days.ago
    )

    sign_in_as @customer
    post reopen_request_path(request_record)

    assert_redirected_to request_path(request_record)
    request_record.reload
    assert_equal "open", request_record.status
    assert_not_nil request_record.awaiting_since
    assert_nil request_record.answered_at
  end
end
