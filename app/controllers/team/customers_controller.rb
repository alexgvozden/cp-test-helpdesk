class Team::CustomersController < Team::BaseController
  def index
    @companies = Company.order(:name)
  end

  def show
    @company = Company.find(params[:id])
    @users = @company.users.order(:name)
    @machines = @company.machines.order(:kind, :model)
    @requests = @company.requests.includes(:machine, :assignee, :user).order(created_at: :desc, id: :desc)
  end
end
