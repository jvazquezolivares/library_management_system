# Base controller for all API endpoints.
#
# Provides:
#   - Pundit authorization (include Pundit::Authorization)
#   - Centralized error handling for common exceptions
#
# Error responses follow a consistent envelope:
#   Single error:  { "error": "message" }
#   Field errors:  { "errors": { "field": ["message", ...] } }
class ApplicationController < ActionController::API
  include Pundit::Authorization

  # 404 — ActiveRecord::RecordNotFound
  # Response: { "error": "{Model} not found" }
  rescue_from ActiveRecord::RecordNotFound do |e|
    resource = e.model || "Record"
    render json: { error: "#{resource} not found" }, status: :not_found
  end

  # 422 — ActiveRecord::RecordInvalid
  # Response: { "errors": { "field": ["message", ...] } }
  rescue_from ActiveRecord::RecordInvalid do |e|
    render json: { errors: e.record.errors }, status: :unprocessable_entity
  end

  # 403 — Pundit::NotAuthorizedError
  # Response: { "error": "You are not authorized to perform this action" }
  rescue_from Pundit::NotAuthorizedError do
    render json: { error: "You are not authorized to perform this action" }, status: :forbidden
  end

  # 422 — ActionController::ParameterMissing
  # Response: { "error": "param is missing or the value is empty: ..." }
  rescue_from ActionController::ParameterMissing do |e|
    render json: { error: e.message }, status: :unprocessable_entity
  end
end
