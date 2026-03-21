require 'rails_helper'

RSpec.describe "Books", type: :request do
  let(:json) { JSON.parse(response.body) }
  let(:json_headers) { { "Content-Type" => "application/json" } }

  describe "GET /api/v1/books" do
    let!(:books) { create_list(:book, 3) }

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns paginated list with meta" do
        get "/api/v1/books", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["books"].length).to eq(3)
        expect(json["meta"]).to include(
          "current_page" => 1,
          "total_pages"  => 1,
          "total_count"  => 3
        )
      end

      it "returns books matching search query" do
        target = create(:book, title: "Ruby on Rails Guide")

        get "/api/v1/books", params: { query: "Ruby on Rails" }, headers: auth_headers

        expect(response).to have_http_status(:ok)
        titles = json["books"].map { |b| b["title"] }
        expect(titles).to include(target.title)
      end

      it "returns all books when query is empty" do
        get "/api/v1/books", params: { query: "" }, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["meta"]["total_count"]).to eq(Book.count)
      end

      it "handles special characters in query without error" do
        get "/api/v1/books", params: { query: "!@#$%^&*()" }, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["books"]).to be_an(Array)
      end
    end

    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "returns paginated list" do
        get "/api/v1/books", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json["books"]).to be_an(Array)
      end
    end

    context "when unauthenticated" do
      it "returns 401" do
        get "/api/v1/books"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "POST /api/v1/books" do
    let(:valid_params) do
      {
        book: {
          title:        "Clean Code",
          author:       "Robert C. Martin",
          genre:        "Technology",
          isbn:         "9780132350884",
          total_copies: 5
        }
      }
    end

    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "creates a book and returns 201 with available_copies equal to total_copies" do
        post "/api/v1/books",
             params: valid_params.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:created)
        expect(json["title"]).to eq("Clean Code")
        expect(json["available_copies"]).to eq(5)
        expect(json["total_copies"]).to eq(5)
        expect(json["cover_url"]).to eq("https://covers.openlibrary.org/b/isbn/9780132350884-M.jpg")
      end

      it "returns 422 when required field is missing" do
        post "/api/v1/books",
             params: { book: valid_params[:book].except(:title) }.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it "returns 422 for duplicate ISBN" do
        create(:book, isbn: "9780132350884")

        post "/api/v1/books",
             params: valid_params.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns 403" do
        post "/api/v1/books",
             params: valid_params.to_json,
             headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "GET /api/v1/books/:id" do
    include_context "authenticated as member"

    let!(:book) { create(:book) }

    it "returns 200 with book details" do
      get "/api/v1/books/#{book.id}", headers: auth_headers

      expect(response).to have_http_status(:ok)
      expect(json["id"]).to eq(book.id)
      expect(json["title"]).to eq(book.title)
      expect(json["cover_url"]).to eq("https://covers.openlibrary.org/b/isbn/#{book.isbn}-M.jpg")
    end

    it "returns 404 when book not found" do
      get "/api/v1/books/0", headers: auth_headers

      expect(response).to have_http_status(:not_found)
      expect(json["error"]).to eq("Book not found")
    end
  end

  describe "PATCH /api/v1/books/:id" do
    let!(:book) { create(:book, title: "Original Title") }

    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "updates the book and returns 200 with updated data" do
        patch "/api/v1/books/#{book.id}",
              params: { book: { title: "Updated Title" } }.to_json,
              headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:ok)
        expect(json["title"]).to eq("Updated Title")
      end
    end

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns 403" do
        patch "/api/v1/books/#{book.id}",
              params: { book: { title: "Hacked Title" } }.to_json,
              headers: auth_headers.merge(json_headers)

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "DELETE /api/v1/books/:id" do
    context "when authenticated as librarian" do
      include_context "authenticated as librarian"

      it "deletes a book with no borrowings and returns 204" do
        book = create(:book)

        delete "/api/v1/books/#{book.id}", headers: auth_headers

        expect(response).to have_http_status(:no_content)
        expect(Book.exists?(book.id)).to be false
      end

      it "returns 422 when book has active borrowings" do
        book = create(:book)
        create(:borrowing, book: book)

        delete "/api/v1/books/#{book.id}", headers: auth_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(json["error"]).to be_present
      end
    end

    context "when authenticated as member" do
      include_context "authenticated as member"

      it "returns 403" do
        book = create(:book)

        delete "/api/v1/books/#{book.id}", headers: auth_headers

        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
