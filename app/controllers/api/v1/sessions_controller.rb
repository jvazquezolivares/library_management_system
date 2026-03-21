module Api
  module V1
    class SessionsController < Devise::SessionsController
      respond_to :json

      # In API mode with JWT, Devise's verify_signed_out_user callback
      # always thinks the user is signed out (no session store), so it
      # short-circuits with 401 before destroy runs. Skip it and rely
      # on authenticate_user! instead.
      skip_before_action :verify_signed_out_user, only: :destroy
      before_action :authenticate_user!, only: :destroy
      before_action :store_current_user, only: :destroy

      private

      def store_current_user
        @current_user_present = current_user.present?
      end

      def respond_with(resource, _opts = {})
        token = request.env["warden-jwt_auth.token"]
        render json: {
          token: token,
          user: {
            id: resource.id,
            email: resource.email,
            user_type: resource.user_type
          }
        }, status: :ok
      end

      def respond_to_on_destroy(non_navigational_status: :no_content)
        if @current_user_present
          render json: {}, status: non_navigational_status
        else
          render json: { error: "You need to sign in or sign up before continuing" }, status: :unauthorized
        end
      end
    end
  end
end
