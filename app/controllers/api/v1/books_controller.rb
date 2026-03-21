module Api
  module V1
    # CRUD for Book resources. All actions require authentication.
    # Create, update, and destroy are restricted to Librarians via BookPolicy.
    #
    # Response shape for a single book:
    #   { "id", "title", "author", "genre", "isbn", "total_copies",
    #     "available_copies", "cover_url", "created_at", "updated_at" }
    class BooksController < ApplicationController
      before_action :authenticate_user!
      before_action :set_book, only: %i[show update destroy]

      # GET /api/v1/books
      # Params: ?query= (optional search), ?page= (pagination), ?per_page= (default 10)
      # Response: { "books": [...], "meta": { "current_page", "total_pages", "total_count" } }
      def index
        books = SearchBooksService.call(params[:query])
                                  .page(params[:page])
                                  .per(params[:per_page] || 10)

        render json: {
          books: books.map { |b| book_json(b) },
          meta: {
            current_page: books.current_page,
            total_pages:  books.total_pages,
            total_count:  books.total_count
          }
        }
      end

      # GET /api/v1/books/:id
      # Success: 200 { book }
      # Failure: 404 { "error": "Book not found" }
      def show
        render json: book_json(@book)
      end

      # POST /api/v1/books
      # Request:  { "book": { "title", "author", "genre", "isbn", "total_copies" } }
      # Success:  201 { book } — available_copies is set equal to total_copies
      # Failure:  403 (non-librarian) | 422 (validation errors)
      def create
        authorize Book
        book = Book.create!(
          title:            book_params[:title],
          author:           book_params[:author],
          genre:            book_params[:genre],
          isbn:             book_params[:isbn],
          total_copies:     book_params[:total_copies],
          available_copies: book_params[:total_copies],
          image_url:        book_params[:image_url]
        )
        render json: book_json(book), status: :created
      end

      # PATCH /api/v1/books/:id
      # Request:  { "book": { ...fields to update... } }
      # Success:  200 { book }
      # Failure:  403 (non-librarian) | 404 | 422
      def update
        authorize @book
        @book.update!(book_params)
        render json: book_json(@book)
      end

      # DELETE /api/v1/books/:id
      # Success:  204 (no content)
      # Failure:  403 (non-librarian) | 404 | 422 (active borrowings exist)
      def destroy
        authorize @book
        @book.destroy!
        head :no_content
      rescue ActiveRecord::DeleteRestrictionError, ActiveRecord::RecordNotDestroyed => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      private

      def set_book
        @book = Book.find(params[:id])
      end

      def book_params
        params.require(:book).permit(:title, :author, :genre, :isbn, :total_copies, :available_copies, :image_url)
      end

      def book_json(book)
        {
          id:               book.id,
          title:            book.title,
          author:           book.author,
          genre:            book.genre,
          isbn:             book.isbn,
          total_copies:     book.total_copies,
          available_copies: book.available_copies,
          image_url:        book.image_url,
          cover_url:        book.image_url.presence || "https://covers.openlibrary.org/b/isbn/#{book.isbn}-M.jpg",
          created_at:       book.created_at,
          updated_at:       book.updated_at
        }
      end
    end
  end
end
