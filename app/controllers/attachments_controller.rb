class AttachmentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_request_and_attachment

  def show
    send_data @attachment.blob.download,
      filename: @attachment.filename.to_s,
      type: @attachment.content_type,
      disposition: "inline"
  end

  def preview
    blob = @attachment.blob
    raise ActiveRecord::RecordNotFound unless blob.image?

    variant = blob.variant(resize_to_limit: ProcessAttachmentJob::PREVIEW_DIMENSIONS).processed
    send_data variant.download,
      filename: "preview-#{blob.filename.base}.png",
      type: variant.content_type,
      disposition: "inline"
  end

  private

  def set_request_and_attachment
    scope = current_user.team? ? Request.all : current_user.company.requests
    @request = scope.find(params[:request_id])
    @attachment = @request.files.attachments.find(params[:id])
  end
end
