module Api
  module V1
    class BooksController < ApplicationController
      before_action :authenticate_user!
      before_action :set_book, only: %i[show update destroy]

      # GET /api/v1/books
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
      def show
        render json: book_json(@book)
      end

      # POST /api/v1/books
      def create
        authorize Book
        book = Book.create!(
          title:            book_params[:title],
          author:           book_params[:author],
          genre:            book_params[:genre],
          isbn:             book_params[:isbn],
          total_copies:     book_params[:total_copies],
          available_copies: book_params[:total_copies]
        )
        render json: book_json(book), status: :created
      end

      # PATCH /api/v1/books/:id
      def update
        authorize @book
        @book.update!(book_params)
        render json: book_json(@book)
      end

      # DELETE /api/v1/books/:id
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
        params.require(:book).permit(:title, :author, :genre, :isbn, :total_copies, :available_copies)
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
          cover_url:        "https://covers.openlibrary.org/b/isbn/#{book.isbn}-M.jpg",
          created_at:       book.created_at,
          updated_at:       book.updated_at
        }
      end
    end
  end
end
