module Api
  module V1
    class SessionsController < Devise::SessionsController
      respond_to :json

      private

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
        render json: {}, status: non_navigational_status
      end
    end
  end
end
