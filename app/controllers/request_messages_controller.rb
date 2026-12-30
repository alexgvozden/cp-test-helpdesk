class RequestMessagesController < ApplicationController
  before_action :require_customer!

  def create
    request = current_user.company.requests.find(params[:request_id])
    body = params.require(:message).permit(:body)[:body]
    message = request.messages.build(body: body, user: current_user, internal: false)

    if message.save
      redirect_to request, notice: "Reply sent."
    else
      redirect_to request, alert: message.errors.full_messages.to_sentence
    end
  end
end
