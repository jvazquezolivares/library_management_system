require 'rails_helper'

RSpec.describe "Dashboards", type: :request do
  let(:json) { JSON.parse(response.body) }

  describe "GET /api/v1/dashboards/member" do
    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns 200 with active borrowings" do
        book = create(:book)
        create(:borrowing, member: current_user, book: book)

        get "/api/v1/dashboards/member", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["active_borrowings"]).to be_an(Array)
        expect(json["active_borrowings"].length).to eq(1)
      end

      it "includes book title and author in each borrowing" do
        book = create(:book, title: "Test Book", author: "Test Author")
        create(:borrowing, member: current_user, book: book)

        get "/api/v1/dashboards/member", headers: auth_headers

        borrowing_json = json["active_borrowings"].first
        expect(borrowing_json["book"]["title"]).to eq("Test Book")
        expect(borrowing_json["book"]["author"]).to eq("Test Author")
        expect(borrowing_json).to have_key("borrowed_at")
        expect(borrowing_json).to have_key("due_at")
        expect(borrowing_json).to have_key("overdue")
      end

      it "sets overdue: false for a non-overdue active borrowing" do
        create(:borrowing, member: current_user)

        get "/api/v1/dashboards/member", headers: auth_headers

        expect(json["active_borrowings"].first["overdue"]).to eq(false)
      end

      it "sets overdue: true for an overdue borrowing" do
        create(:borrowing, :overdue, member: current_user)

        get "/api/v1/dashboards/member", headers: auth_headers

        expect(json["active_borrowings"].first["overdue"]).to eq(true)
      end

      it "does not include returned borrowings" do
        create(:borrowing, :returned, member: current_user)

        get "/api/v1/dashboards/member", headers: auth_headers

        expect(json["active_borrowings"]).to be_empty
      end

      it "only shows the current member's borrowings" do
        other_member = create(:user, :member)
        create(:borrowing, member: current_user)
        create(:borrowing, member: other_member)

        get "/api/v1/dashboards/member", headers: auth_headers

        expect(json["active_borrowings"].length).to eq(1)
      end
    end

    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns 403" do
        get "/api/v1/dashboards/member", headers: auth_headers

        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        get "/api/v1/dashboards/member"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/dashboards/librarian" do
    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns 200 with correct stats" do
        get "/api/v1/dashboards/librarian", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json).to have_key("total_books")
        expect(json).to have_key("total_borrowed")
        expect(json).to have_key("books_due_today")
        expect(json).to have_key("overdue_members")
      end

      it "returns total_books as sum of all Book.total_copies" do
        create(:book, total_copies: 5)
        create(:book, total_copies: 3)

        get "/api/v1/dashboards/librarian", headers: auth_headers

        expect(json["total_books"]).to eq(8)
      end

      it "returns total_borrowed as count of active borrowings" do
        member = create(:user, :member)
        create(:borrowing, member: member)
        create(:borrowing, member: member)
        create(:borrowing, :returned, member: member)

        get "/api/v1/dashboards/librarian", headers: auth_headers

        expect(json["total_borrowed"]).to eq(2)
      end

      it "returns books_due_today as count of active borrowings due today" do
        member = create(:user, :member)
        create(:borrowing, member: member, due_at: Time.current)
        create(:borrowing, member: member, due_at: 5.days.from_now)

        get "/api/v1/dashboards/librarian", headers: auth_headers

        expect(json["books_due_today"]).to eq(1)
      end

      it "returns overdue_members with id, email, and overdue_count" do
        member = create(:user, :member)
        create(:borrowing, :overdue, member: member)
        create(:borrowing, :overdue, member: member)

        get "/api/v1/dashboards/librarian", headers: auth_headers

        overdue = json["overdue_members"].find { |m| m["id"] == member.id }
        expect(overdue).to be_present
        expect(overdue["email"]).to eq(member.email)
        expect(overdue["overdue_count"]).to eq(2)
      end

      it "does not include members with no overdue borrowings in overdue_members" do
        member = create(:user, :member)
        create(:borrowing, member: member)

        get "/api/v1/dashboards/librarian", headers: auth_headers

        expect(json["overdue_members"]).to be_empty
      end
    end

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns 403" do
        get "/api/v1/dashboards/librarian", headers: auth_headers

        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        get "/api/v1/dashboards/librarian"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
