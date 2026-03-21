require 'rails_helper'

RSpec.describe "Borrowings", type: :request do
  let(:json) { JSON.parse(response.body) }
  let(:json_headers) { { "Content-Type" => "application/json" } }

  describe "POST /api/v1/borrowings" do
    context "when authenticated as member" do
      include_context "authenticated as member"

      let(:book) { create(:book) }

      it "borrows an available book and returns 201" do
        post "/api/v1/borrowings",
             params: { book_id: book.id }.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:created)
        expect(json["book"]["id"]).to eq(book.id)
        expect(json["member"]["id"]).to eq(current_user.id)
        expect(json["returned_at"]).to be_nil
        expect(json).to have_key("overdue")
      end

      it "returns 422 when book has no available copies" do
        unavailable_book = create(:book, available_copies: 0, total_copies: 1)

        post "/api/v1/borrowings",
             params: { book_id: unavailable_book.id }.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["error"]).to be_present
      end

      it "returns 422 when member tries to borrow the same book twice" do
        create(:borrowing, member: current_user, book: book)

        post "/api/v1/borrowings",
             params: { book_id: book.id }.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["error"]).to include("already have this book borrowed")
      end

      it "returns 422 when book is not found" do
        post "/api/v1/borrowings",
             params: { book_id: 0 }.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["error"]).to eq("Book not found")
      end
    end

    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns 403" do
        book = create(:book)

        post "/api/v1/borrowings",
             params: { book_id: book.id }.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        post "/api/v1/borrowings",
             params: { book_id: 1 }.to_json,
             headers: json_headers

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "PATCH /api/v1/borrowings/:id/return" do
    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns an active borrowing and responds with 200" do
        borrowing = create(:borrowing)

        patch "/api/v1/borrowings/#{borrowing.id}/return", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["returned_at"]).to be_present
        expect(json["id"]).to eq(borrowing.id)
      end

      it "returns 422 when borrowing is already returned" do
        borrowing = create(:borrowing, :returned)

        patch "/api/v1/borrowings/#{borrowing.id}/return", headers: auth_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["error"]).to include("already been returned")
      end

      it "returns 404 when borrowing is not found" do
        patch "/api/v1/borrowings/0/return", headers: auth_headers

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns 403" do
        borrowing = create(:borrowing, member: current_user)

        patch "/api/v1/borrowings/#{borrowing.id}/return", headers: auth_headers

        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        borrowing = create(:borrowing)

        patch "/api/v1/borrowings/#{borrowing.id}/return"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/borrowings" do
    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns all borrowings including other members'" do
        member_a = create(:user, :member)
        member_b = create(:user, :member)
        create(:borrowing, member: member_a)
        create(:borrowing, member: member_b)

        get "/api/v1/borrowings", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["borrowings"].length).to eq(2)
      end
    end

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns only own borrowings" do
        other_member = create(:user, :member)
        own_borrowing = create(:borrowing, member: current_user)
        create(:borrowing, member: other_member)

        get "/api/v1/borrowings", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["borrowings"].length).to eq(1)
        expect(json["borrowings"].first["id"]).to eq(own_borrowing.id)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        get "/api/v1/borrowings"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/borrowings/:id" do
    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns own borrowing with full JSON shape" do
        borrowing = create(:borrowing, member: current_user)

        get "/api/v1/borrowings/#{borrowing.id}", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["id"]).to eq(borrowing.id)
        expect(json["member"]["id"]).to eq(current_user.id)
        expect(json["book"]).to include("id", "title", "author")
        expect(json).to have_key("borrowed_at")
        expect(json).to have_key("due_at")
        expect(json).to have_key("returned_at")
        expect(json).to have_key("overdue")
      end

      it "can see another member's borrowing (policy: show? = user.present?)" do
        other_member = create(:user, :member)
        other_borrowing = create(:borrowing, member: other_member)

        get "/api/v1/borrowings/#{other_borrowing.id}", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["id"]).to eq(other_borrowing.id)
      end
    end

    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns any borrowing" do
        member = create(:user, :member)
        borrowing = create(:borrowing, member: member)

        get "/api/v1/borrowings/#{borrowing.id}", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["id"]).to eq(borrowing.id)
      end
    end

    context "when borrowing does not exist" do
      include_context "authenticated as member"

      it "returns 404" do
        get "/api/v1/borrowings/0", headers: auth_headers

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        borrowing = create(:borrowing)

        get "/api/v1/borrowings/#{borrowing.id}"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
