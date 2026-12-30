class RequestsController < ApplicationController
  before_action :require_customer!
  before_action :set_request, only: %i[show reopen]

  def index
    @requests = current_user.company.requests
      .includes(:machine, :assignee)
      .order(created_at: :desc, id: :desc)
  end

  def new
    load_machines
    @request = current_user.company.requests.new
  end

  def create
    load_machines
    @request = current_user.company.requests.new(request_params)
    @request.user = current_user

    if @request.save
      enqueue_previews(@request)
      redirect_to @request, notice: "Request sent. Our team will reply here."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @messages = @request.messages.public_only.includes(:user).chronological
    @reply = Message.new
  end

  def reopen
    if @request.open?
      redirect_to @request, notice: "This request is already open."
    else
      @request.reopen!
      redirect_to @request, notice: "Request reopened. Our team will pick it up again."
    end
  end

  private

  def set_request
    @request = current_user.company.requests.find(params[:id])
  end

  def load_machines
    @machines = current_user.company.machines.order(:kind, :model)
  end

  def request_params
    permitted = params.require(:request).permit(:machine_id, :subject, :body, files: [])
    if permitted.key?(:files)
      permitted[:files] = Array(permitted[:files]).reject { |file| file.blank? || (file.respond_to?(:original_filename) && file.original_filename.blank?) }
    end
    permitted
  end

  def enqueue_previews(request)
    request.files.each do |attachment|
      blob = attachment.blob
      ProcessAttachmentJob.perform_later(blob) if blob.image?
    end
  end
end
