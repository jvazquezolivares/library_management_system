module Api
  module V1
    module Dashboards
      # Member dashboard — shows the authenticated member's active borrowings.
      #
      # GET /api/v1/dashboards/member
      #   Auth:     Required (Member only)
      #   Success:  200 { "active_borrowings": [{ "id", "book": { "title", "author" },
      #                    "borrowed_at", "due_at", "overdue": true|false }] }
      #   Failure:  401 (unauthenticated) | 403 (librarian)
      class MemberController < ApplicationController
        before_action :authenticate_user!

        # GET /api/v1/dashboards/member
        def show
          authorize :dashboard, :member_dashboard?

          borrowings = Borrowing.active
                                .where(member_id: current_user.id)
                                .includes(:book)

          render json: {
            active_borrowings: borrowings.map { |b| member_borrowing_json(b) }
          }
        end

        private

        def member_borrowing_json(borrowing)
          {
            id:   borrowing.id,
            book: {
              title:  borrowing.book.title,
              author: borrowing.book.author
            },
            borrowed_at: borrowing.borrowed_at,
            due_at:      borrowing.due_at,
            overdue:     borrowing.overdue?
          }
        end
      end
    end
  end
end
