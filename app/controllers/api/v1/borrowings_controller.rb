module Api
  module V1
    class BorrowingsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_borrowing, only: %i[show return_book]

      # GET /api/v1/borrowings
      def index
        borrowings = policy_scope(Borrowing).includes(:member, :book)
        render json: { borrowings: borrowings.map { |b| borrowing_json(b) } }
      end

      # GET /api/v1/borrowings/:id
      def show
        authorize @borrowing
        render json: borrowing_json(@borrowing)
      end

      # POST /api/v1/borrowings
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
