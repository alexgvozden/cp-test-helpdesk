class Team::RequestsController < Team::BaseController
  def index
    @filters = params.permit(:q, :status, :assignee, :machine_type, :age).to_h.symbolize_keys
    scope = Request.includes(:company, :machine, :assignee, :user)

    scope = scope.where(status: @filters[:status]) if Request::STATUSES.include?(@filters[:status])

    if @filters[:assignee].present?
      if @filters[:assignee] == "unassigned"
        scope = scope.where(assignee_id: nil)
      elsif (assignee_id = @filters[:assignee].to_s.to_i).positive?
        scope = scope.where(assignee_id: assignee_id)
      end
    end

    if Machine::KINDS.include?(@filters[:machine_type])
      scope = scope.joins(:machine).where(machines: { kind: @filters[:machine_type] })
    end

    case @filters[:age]
    when "under_1d"
      scope = scope.where("requests.created_at > ?", 1.day.ago)
    when "1_2d"
      scope = scope.where(requests: { created_at: 2.days.ago..1.day.ago })
    when "3_7d"
      scope = scope.where(requests: { created_at: 7.days.ago..2.days.ago })
    when "over_7d"
      scope = scope.where("requests.created_at < ?", 7.days.ago)
    end

    if @filters[:q].present?
      scope = scope.search(@filters[:q])
    end

    @requests = scope.oldest_waiting_first
    @team_members = User.team.order(:name)
  end

  def show
    @request = Request.includes(:company, :machine, :assignee, :user).find(params[:id])
    @messages = @request.messages.includes(:user).chronological
    @reply = Message.new
    @team_members = User.team.order(:name)
    @saved_answers = SavedAnswer.ordered
  end

  def assign
    request = Request.find(params[:id])
    assignee_id = params[:assignee_id].presence

    if assignee_id && !User.team.exists?(id: assignee_id)
      redirect_to team_request_path(request), alert: "Choose a team member."
      return
    end

    request.update!(assignee_id: assignee_id)
    notice = assignee_id ? "Assigned to #{request.assignee.name}." : "Request is unassigned."
    redirect_to team_request_path(request), notice: notice
  end

  def status
    request = Request.find(params[:id])
    new_status = params[:status].to_s

    unless Request::STATUSES.include?(new_status)
      redirect_to team_request_path(request), alert: "Unknown status."
      return
    end

    request.change_status!(new_status)
    redirect_to team_request_path(request), notice: "Status set to #{new_status.humanize.downcase}."
  end
end
