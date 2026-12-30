class SessionsController < ApplicationController
  def new
    redirect_to(signed_in? && team_user? ? team_root_path : requests_path) if signed_in?
  end

  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)

    if user&.authenticate(params[:password].to_s)
      destination = session[:return_to].presence
      reset_session
      session[:user_id] = user.id
      destination ||= user.team? ? team_root_path : requests_path
      redirect_to destination, notice: "Signed in as #{user.name}."
    else
      flash.now[:alert] = "That email and password did not match."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: "You have signed out."
  end
end
