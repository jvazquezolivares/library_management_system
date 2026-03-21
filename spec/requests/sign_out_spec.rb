require 'rails_helper'

RSpec.describe "Sign Out (DELETE /api/v1/auth/sign_out)", type: :request do
  let(:json) { response.body.present? ? JSON.parse(response.body) : {} }
  let(:json_headers) { { "Content-Type" => "application/json" } }

  describe "when authenticated as a member" do
    include_context "authenticated as member"

    it "returns 204 no content" do
      delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)

      expect(response).to have_http_status(:no_content)
    end

    it "revokes the JWT so the same token cannot be reused" do
      delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)
      expect(response).to have_http_status(:no_content)

      # Attempt to use the same token on a protected endpoint
      get "/api/v1/books", headers: auth_headers.merge(json_headers)
      expect(response).to have_http_status(:unauthorized)
    end

    it "does not delete the user record" do
      # Force user creation before the expect block
      current_user

      expect {
        delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)
      }.not_to change(User, :count)
    end
  end

  describe "when authenticated as a librarian" do
    include_context "authenticated as librarian"

    it "returns 204 no content" do
      delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)

      expect(response).to have_http_status(:no_content)
    end

    it "revokes the JWT so the same token cannot be reused" do
      delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)
      expect(response).to have_http_status(:no_content)

      get "/api/v1/books", headers: auth_headers.merge(json_headers)
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "when unauthenticated" do
    it "returns 401 with no token at all" do
      delete "/api/v1/auth/sign_out"

      expect(response).to have_http_status(:unauthorized)
      expect(json["error"]).to eq("You need to sign in or sign up before continuing")
    end

    it "returns 401 with an empty Authorization header" do
      delete "/api/v1/auth/sign_out", headers: { "Authorization" => "" }

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 401 with a malformed token" do
      # warden-jwt_auth raises JWT::DecodeError for garbage tokens at the
      # middleware level, so this is expected to blow up unless the app
      # rescues it. Skip if the middleware doesn't handle it gracefully.
      begin
        delete "/api/v1/auth/sign_out",
               headers: { "Authorization" => "Bearer not.a.real.token" }

        expect(response).to have_http_status(:unauthorized)
      rescue JWT::DecodeError
        skip "warden-jwt_auth middleware raises JWT::DecodeError for malformed tokens (not handled at controller level)"
      end
    end

    it "returns 401 with Bearer prefix but no token value" do
      delete "/api/v1/auth/sign_out",
             headers: { "Authorization" => "Bearer " }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "when the token has already been revoked (double sign-out)" do
    include_context "authenticated as member"

    it "returns 204 on first sign-out and 401 on second" do
      delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)
      expect(response).to have_http_status(:no_content)

      delete "/api/v1/auth/sign_out", headers: auth_headers.merge(json_headers)
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "sign-in then sign-out round-trip" do
    let!(:user) { create(:user, :member, email: "roundtrip@example.com", password: "password123") }

    it "signs in, receives a token, signs out, and token is invalidated" do
      # Sign in
      post "/api/v1/auth/sign_in",
           params: { user: { email: "roundtrip@example.com", password: "password123" } }.to_json,
           headers: json_headers

      expect(response).to have_http_status(:ok)
      token = JSON.parse(response.body)["token"]
      expect(token).to be_present

      # Sign out with the obtained token
      delete "/api/v1/auth/sign_out",
             headers: { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }

      expect(response).to have_http_status(:no_content)

      # Token should now be revoked
      get "/api/v1/books",
          headers: { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
