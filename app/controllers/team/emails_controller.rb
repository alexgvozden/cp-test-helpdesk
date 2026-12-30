class Team::EmailsController < Team::BaseController
  def index
    @emails = OutboundEmail.recent_first.includes(:request).limit(200)
  end
end
