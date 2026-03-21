class ApplicationController < ActionController::API
  include Pundit::Authorization

  rescue_from ActiveRecord::RecordNotFound do |e|
    resource = e.model || "Record"
    render json: { error: "#{resource} not found" }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |e|
    render json: { errors: e.record.errors }, status: :unprocessable_entity
  end

  rescue_from Pundit::NotAuthorizedError do
    render json: { error: "You are not authorized to perform this action" }, status: :forbidden
  end

  rescue_from ActionController::ParameterMissing do |e|
    render json: { error: e.message }, status: :unprocessable_entity
  end
end
