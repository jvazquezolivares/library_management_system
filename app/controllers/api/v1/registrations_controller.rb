module Api
  module V1
    class RegistrationsController < Devise::RegistrationsController
      respond_to :json

      before_action :configure_sign_up_params, only: [:create]

      # Override create to avoid the session write that Devise does after sign_up.
      # Rails API mode has no session store, so calling sign_in (which Devise does
      # in the default create action) raises DisabledSessionError.
      # We build the resource, skip sign_in, and generate the JWT ourselves.
      def create
        build_resource(sign_up_params)

        resource.save
        yield resource if block_given?

        if resource.persisted?
          token, _payload = Warden::JWTAuth::UserEncoder.new.call(resource, :user, nil)
          render json: {
            token: token,
            user: {
              id:        resource.id,
              email:     resource.email,
              user_type: resource.user_type
            }
          }, status: :created
        else
          clean_up_passwords resource
          render json: { errors: resource.errors }, status: :unprocessable_entity
        end
      rescue ArgumentError
        # Rails enum raises ArgumentError for invalid values (e.g. user_type: "admin")
        resource = User.new
        resource.errors.add(:user_type, "is not included in the list")
        render json: { errors: resource.errors }, status: :unprocessable_entity
      end

      private

      def configure_sign_up_params
        devise_parameter_sanitizer.permit(:sign_up, keys: [:user_type])
      end
    end
  end
end
