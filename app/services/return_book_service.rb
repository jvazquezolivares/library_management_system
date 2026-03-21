# ReturnBookService
#
# Encapsulates the business logic for a Librarian marking a Borrowing as returned.
# Keeps the BorrowingsController thin and makes the return rules independently testable.
#
# Inputs:
#   borrowing_id (Integer) – the ID of the Borrowing record to mark as returned
#
# Output: ServiceResult::Result
#   On success: Result.new(true,  nil,           <Borrowing>)
#   On failure: Result.new(false, <error_string>, nil)
#
# Business rules enforced (in order):
#   1. The Borrowing must exist.
#   2. The Borrowing must not have already been returned (returned_at must be nil).
#   3. Setting returned_at and incrementing available_copies are wrapped in a
#      single transaction so the two writes are always atomic.
#
# Example:
#   result = ReturnBookService.call(params[:id])
#   return render json: { error: result.error }, status: 422 unless result.success?
#   render json: result.data, status: 200
class ReturnBookService
  Result = ServiceResult::Result

  # Convenience class-level entry point.
  def self.call(borrowing_id)
    new(borrowing_id).call
  end

  def initialize(borrowing_id)
    @borrowing_id = borrowing_id
  end

  def call
    # --- Guard: borrowing must exist --------------------------------------
    borrowing = Borrowing.includes(:member, :book).find_by(id: @borrowing_id)
    return Result.new(false, "Borrowing not found", nil) unless borrowing

    # --- Guard: borrowing must still be active ----------------------------
    # A nil returned_at means the book is still out on loan.
    # If returned_at is already set the book has been returned previously.
    unless borrowing.returned_at.nil?
      return Result.new(false, "This book has already been returned", nil)
    end

    # --- Atomic write: set returned_at + increment available_copies -------
    # Both writes are wrapped in a transaction so a failure in either one
    # rolls back the other, keeping the borrowing record and inventory in sync.
    ActiveRecord::Base.transaction do
      borrowing.update!(returned_at: Time.current)
      borrowing.book.increment!(:available_copies)
    end

    Result.new(true, nil, borrowing)
  rescue ActiveRecord::RecordInvalid => e
    # Catches unexpected validation errors raised inside the transaction.
    Result.new(false, e.message, nil)
  end
end
