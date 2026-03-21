module Api
  module V1
    module Dashboards
      # Librarian dashboard — system-wide stats and overdue member info.
      #
      # GET /api/v1/dashboards/librarian
      #   Auth:     Required (Librarian only)
      #   Success:  200 { "total_books": N, "total_borrowed": N, "books_due_today": N,
      #                    "overdue_members": [{ "id", "email", "overdue_count" }] }
      #   Failure:  401 (unauthenticated) | 403 (member)
      class LibrarianController < ApplicationController
        before_action :authenticate_user!

        # GET /api/v1/dashboards/librarian
        def show
          authorize :dashboard, :librarian_dashboard?

          overdue_members = User.joins(:borrowings)
                               .where(borrowings: { returned_at: nil })
                               .where("borrowings.due_at < ?", Time.current)
                               .select("users.id, users.email, COUNT(borrowings.id) AS overdue_count")
                               .group("users.id, users.email")

          render json: {
            total_books:    Book.sum(:total_copies),
            total_borrowed: Borrowing.active.count,
            books_due_today: Borrowing.active.where(due_at: Date.current.all_day).count,
            overdue_members: overdue_members.map do |u|
              { id: u.id, email: u.email, overdue_count: u.overdue_count.to_i }
            end
          }
        end
      end
    end
  end
end
