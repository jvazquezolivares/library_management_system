# BorrowBookService
#
# Encapsulates the business logic for a Member borrowing a Book.
# Keeps the BorrowingsController thin and makes the rules independently testable.
#
# Inputs:
#   member  (User)    – the authenticated Member initiating the borrow
#   book_id (Integer) – the ID of the Book to borrow
#
# Output: ServiceResult::Result
#   On success: Result.new(true,  nil,           <Borrowing>)
#   On failure: Result.new(false, <error_string>, nil)
#
# Business rules enforced (in order):
#   1. The Book must exist.
#   2. The Member must not already have an active borrowing for the same Book.
#   3. The Book must have at least one available copy.
#   4. Creation of the Borrowing and decrement of available_copies are wrapped
#      in a single transaction so the two writes are always atomic.
#
# Example:
#   result = BorrowBookService.call(current_user, params[:book_id])
#   return render json: { error: result.error }, status: 422 unless result.success?
#   render json: result.data, status: 201
class BorrowBookService
  # Delegate to ServiceResult::Result so callers have a single, consistent
  # return type across all service objects.
  Result = ServiceResult::Result

  # Convenience class-level entry point — mirrors the instance #call interface
  # so callers never need to instantiate the service manually.
  def self.call(member, book_id)
    new(member, book_id).call
  end

  def initialize(member, book_id)
    @member  = member
    @book_id = book_id
  end

  def call
    # --- Guard: book must exist -------------------------------------------
    book = Book.find_by(id: @book_id)
    return Result.new(false, "Book not found", nil) unless book

    # --- Atomic write with pessimistic lock -------------------------------
    # We acquire a row-level lock (SELECT … FOR UPDATE) on the book inside
    # the transaction. This serialises concurrent borrows for the same book
    # so the available_copies check and decrement cannot race.
    #
    # Defence-in-depth layers:
    #   1. Pessimistic lock  – serialises concurrent requests at the DB row
    #   2. Partial unique index (borrowings_active_unique) – prevents
    #      duplicate active borrowings even if the app-level check is bypassed
    #   3. CHECK constraint (available_copies >= 0) – last-resort guard
    borrowing = nil
    ActiveRecord::Base.transaction do
      book = Book.lock.find(book.id)  # SELECT … FOR UPDATE

      if Borrowing.active.exists?(member_id: @member.id, book_id: book.id)
        return Result.new(false, "You already have this book borrowed", nil)
      end

      unless book.available_copies > 0
        return Result.new(false, "Book is not available. 0 copies available", nil)
      end

      borrowing = Borrowing.create!(
        member:      @member,
        book:        book,
        borrowed_at: Time.current,
        due_at:      14.days.from_now  # Loan_Period = 14 days (Requirement 4.1)
      )
      book.decrement!(:available_copies)
    end

    Result.new(true, nil, borrowing)
  rescue ActiveRecord::RecordInvalid => e
    Result.new(false, e.message, nil)
  end
end
