module Api
  module V1
    # Manages borrowing lifecycle. Members can borrow books; Librarians can return them.
    # Index/show are available to any authenticated user (scoped by BorrowingPolicy).
    #
    # Response shape for a single borrowing:
    #   { "id", "member": { "id", "email" }, "book": { "id", "title", "author" },
    #     "borrowed_at", "due_at", "returned_at", "overdue": true|false }
    class BorrowingsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_borrowing, only: %i[show]
      before_action :set_borrowing_lightweight, only: %i[return_book]

      # GET /api/v1/borrowings
      # Librarians see all borrowings; Members see only their own (via policy_scope).
      # Response: { "borrowings": [...] }
      def index
        borrowings = policy_scope(Borrowing).includes(:member, :book)
        render json: { borrowings: borrowings.map { |b| borrowing_json(b) } }
      end

      # GET /api/v1/borrowings/:id
      # Success: 200 { borrowing }
      # Failure: 403 (member accessing another member's record) | 404
      def show
        authorize @borrowing
        render json: borrowing_json(@borrowing)
      end

      # POST /api/v1/borrowings
      # Request:  { "book_id": 1 }
      # Success:  201 { borrowing } — due_at is 14 days from now, available_copies decremented
      # Failure:  403 (librarian) | 404 (book not found) | 422 (unavailable / already borrowed)
      def create
        authorize Borrowing
        result = BorrowBookService.call(current_user, params[:book_id])

        if result.success?
          render json: borrowing_json(result.data), status: :created
        else
          render json: { error: result.error }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/borrowings/:id/return
      # Success:  200 { borrowing } — returned_at set, available_copies incremented
      # Failure:  403 (member) | 404 | 422 (already returned)
      def return_book
        authorize @borrowing, :return?
        result = ReturnBookService.call(@borrowing.id)

        if result.success?
          render json: borrowing_json(result.data)
        else
          render json: { error: result.error }, status: :unprocessable_entity
        end
      end

      private

      def set_borrowing
        @borrowing = Borrowing.includes(:member, :book).find(params[:id])
      end

      # Lightweight find for actions where the service re-fetches with its own lock.
      def set_borrowing_lightweight
        @borrowing = Borrowing.find(params[:id])
      end

      def borrowing_json(borrowing)
        {
          id:          borrowing.id,
          member: {
            id:    borrowing.member.id,
            email: borrowing.member.email
          },
          book: {
            id:     borrowing.book.id,
            title:  borrowing.book.title,
            author: borrowing.book.author
          },
          borrowed_at: borrowing.borrowed_at,
          due_at:      borrowing.due_at,
          returned_at: borrowing.returned_at,
          overdue:     borrowing.overdue?
        }
      end
    end
  end
end
