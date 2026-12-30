module Team
  class BaseController < ApplicationController
    before_action :require_team!
  end
end
