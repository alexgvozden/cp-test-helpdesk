class Team::RequestMessagesController < Team::BaseController
  def create
    request = Request.find(params[:request_id])
    attrs = params.require(:message).permit(:body, :internal)
    internal = ActiveModel::Type::Boolean.new.cast(attrs[:internal]) || false
    message = request.messages.build(body: attrs[:body], user: current_user, internal: internal)

    if message.save
      notice = internal ? "Internal note added." : "Reply sent; the request is marked answered."
      redirect_to team_request_path(request), notice: notice
    else
      redirect_to team_request_path(request), alert: message.errors.full_messages.to_sentence
    end
  end
end
