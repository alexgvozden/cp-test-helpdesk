class ApplicationController < ActionController::Base
  helper_method :current_user, :signed_in?, :team_user?, :customer_user?

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  private

  def current_user
    return @current_user if defined?(@current_user)
    @current_user = session[:user_id] ? User.find_by(id: session[:user_id]) : nil
  end

  def signed_in?
    current_user.present?
  end

  def team_user?
    current_user&.team? || false
  end

  def customer_user?
    current_user&.customer? || false
  end

  def authenticate_user!
    return if signed_in?

    session[:return_to] = request.fullpath if request.get? && !request.xhr?
    redirect_to sign_in_path, alert: "Please sign in to continue."
  end

  def require_customer!
    authenticate_user!
    return if performed?
    redirect_to team_root_path, alert: "That page is for customers." unless current_user.customer?
  end

  def require_team!
    authenticate_user!
    return if performed?
    redirect_to requests_path, alert: "That page is for the Fernway team." unless current_user.team?
  end

  def render_not_found
    respond_to do |format|
      format.html { render "errors/not_found", status: :not_found }
      format.any { head :not_found }
    end
  end
end
