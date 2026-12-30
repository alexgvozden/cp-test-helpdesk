require "test_helper"

class ProcessAttachmentJobTest < ActiveSupport::TestCase
  test "makes a small preview for an uploaded picture" do
    company = create_company
    printer = create_machine(company: company)
    customer = create_customer(company: company)
    request_record = create_request(company: company, machine: printer, user: customer)

    request_record.files.attach(
      io: StringIO.new(png_bytes(width: 800, height: 600)),
      filename: "wide-photo.png",
      content_type: "image/png"
    )
    blob = request_record.files.blobs.last
    assert_nil blob.metadata["previewed"]

    ProcessAttachmentJob.perform_now(blob)
    blob.reload

    assert_equal true, blob.metadata["previewed"]
    assert ActiveStorage::VariantRecord.exists?(blob_id: blob.id)
    variant = blob.variant(resize_to_limit: ProcessAttachmentJob::PREVIEW_DIMENSIONS).processed
    assert variant.image.present?
    assert blob.service.exist?(variant.key)
  end
end
