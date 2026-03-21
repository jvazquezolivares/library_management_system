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

    # --- Guard: no active borrowing for this member + book pair -----------
    # The partial unique index on (member_id, book_id) WHERE returned_at IS NULL
    # enforces this at the DB level too, but we check here first to return a
    # friendly message rather than a constraint violation.
    if Borrowing.active.exists?(member_id: @member.id, book_id: book.id)
      return Result.new(false, "You already have this book borrowed", nil)
    end

    # --- Guard: at least one copy must be available -----------------------
    unless book.available_copies > 0
      return Result.new(false, "Book is not available. 0 copies available", nil)
    end

    # --- Atomic write: create borrowing + decrement available_copies ------
    # Both writes are wrapped in a transaction so a failure in either one
    # rolls back the other, preventing inventory from going out of sync.
    borrowing = nil
    ActiveRecord::Base.transaction do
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
    # Catches validation errors raised inside the transaction (e.g. a race
    # condition that slips past the application-level guard above).
    Result.new(false, e.message, nil)
  end
end
