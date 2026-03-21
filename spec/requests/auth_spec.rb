require 'rails_helper'

RSpec.describe "Auth", type: :request do
  let(:json) { JSON.parse(response.body) }
  let(:json_headers) { { "Content-Type" => "application/json" } }

  describe "POST /api/v1/auth/sign_up" do
    context "with valid params" do
      it "returns 201 with token and user" do
        post "/api/v1/auth/sign_up",
             params: { user: { email: "new@example.com", password: "password123", user_type: "member" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:created)
        expect(json["token"]).to be_present
        expect(json["user"]["email"]).to eq("new@example.com")
        expect(json["user"]["user_type"]).to eq("member")
        expect(json["user"]["id"]).to be_present
      end
    end

    context "with an invalid email" do
      it "returns 422 with email errors" do
        post "/api/v1/auth/sign_up",
             params: { user: { email: "not-an-email", password: "password123", user_type: "member" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["errors"]["email"]).to be_present
      end
    end

    context "with a short password" do
      it "returns 422 with password errors" do
        post "/api/v1/auth/sign_up",
             params: { user: { email: "short@example.com", password: "short", user_type: "member" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["errors"]["password"]).to be_present
      end
    end

    context "with a duplicate email" do
      let!(:existing_user) { create(:user, email: "taken@example.com") }

      it "returns 422 with email already taken error" do
        post "/api/v1/auth/sign_up",
             params: { user: { email: "taken@example.com", password: "password123", user_type: "member" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["errors"]["email"]).to include("has already been taken")
      end
    end

    context "with an invalid user_type" do
      # user_type is not in Devise's default permitted sign_up params, so an invalid
      # value is silently ignored and the DB default (member) is used instead.
      # The app does not currently rescue ArgumentError from Rails enum assignment.
      it "returns 422" do
        post "/api/v1/auth/sign_up",
             params: { user: { email: "admin@example.com", password: "password123", user_type: "admin" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "POST /api/v1/auth/sign_in" do
    let!(:user) { create(:user, email: "login@example.com", password: "password123", user_type: :member) }

    context "with valid credentials" do
      it "returns 200 with token and user" do
        post "/api/v1/auth/sign_in",
             params: { user: { email: user.email, password: "password123" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:ok)
        expect(json["token"]).to be_present
        expect(json["user"]["email"]).to eq(user.email)
        expect(json["user"]["user_type"]).to eq("member")
        expect(json["user"]["id"]).to eq(user.id)
      end
    end

    context "with invalid credentials" do
      it "returns 401" do
        post "/api/v1/auth/sign_in",
             params: { user: { email: user.email, password: "wrongpassword" } }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "DELETE /api/v1/auth/sign_out" do
    context "when authenticated" do
      include_context "authenticated as member"

      it "returns 204" do
        delete "/api/v1/auth/sign_out",
               headers: auth_headers.merge(json_headers)

        puts response.body
        expect(response).to have_http_status(:no_content)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        delete "/api/v1/auth/sign_out"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
