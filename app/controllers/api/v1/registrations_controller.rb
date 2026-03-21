module Api
  module V1
    # Handles user registration via Devise.
    #
    # POST /api/v1/auth/sign_up
    #   Request:  { "user": { "email": "...", "password": "...", "user_type": "member"|"librarian" } }
    #   Success:  201 { "token": "eyJ...", "user": { "id": 1, "email": "...", "user_type": "member" } }
    #   Failure:  422 { "errors": { "email": ["is invalid"], ... } }
    class RegistrationsController < Devise::RegistrationsController
      respond_to :json

      before_action :configure_sign_up_params, only: [ :create ]

      # POST /api/v1/auth/sign_up
      # Creates a new User and returns a JWT token.
      # Overrides Devise's default create to skip session-based sign_in
      # (Rails API mode has no session store) and manually encode the JWT.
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
        devise_parameter_sanitizer.permit(:sign_up, keys: [ :user_type ])
      end
    end
  end
end
