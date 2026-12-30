require "test_helper"

class RequestTest < ActiveSupport::TestCase
  setup do
    @company = create_company
    @printer = create_machine(company: @company)
    @customer = create_customer(company: @company)
  end

  test "request accepts pictures and PDFs but rejects too many files or other file types" do
    file = ->(name, type) { { io: StringIO.new(png_bytes), filename: name, content_type: type } }

    too_many = Request.new(
      company: @company, machine: @printer, user: @customer, subject: "Lots of files", body: "Five photos.",
      files: 5.times.map { |i| file.call("photo-#{i}.png", "image/png") }
    )
    assert_not too_many.valid?
    assert_includes too_many.errors[:files].join, "at most 4 files"

    wrong_type = Request.new(
      company: @company, machine: @printer, user: @customer, subject: "Wrong file", body: "A text file.",
      files: [ { io: StringIO.new("plain text notes"), filename: "notes.txt", content_type: "text/plain" } ]
    )
    assert_not wrong_type.valid?
    assert_includes wrong_type.errors[:files].join, "must be a picture or a PDF"

    good = Request.new(
      company: @company, machine: @printer, user: @customer, subject: "Good files", body: "Photo and PDF.",
      files: [ file.call("photo.png", "image/png"), file.call("service.pdf", "application/pdf") ]
    )
    assert good.valid?, good.errors.full_messages.to_sentence
  end
end
