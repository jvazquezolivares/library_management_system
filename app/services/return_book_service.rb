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
#      single transaction with pessimistic locking so the two writes are atomic
#      and safe under concurrent access.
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
    borrowing = Borrowing.find_by(id: @borrowing_id)
    return Result.new(false, "Borrowing not found", nil) unless borrowing

    # --- Atomic write with pessimistic lock -------------------------------
    # Lock both the borrowing and book rows to serialise concurrent returns.
    # The returned_at check MUST be inside the lock to prevent two threads
    # from both seeing nil and proceeding.
    ActiveRecord::Base.transaction do
      borrowing.lock!  # SELECT … FOR UPDATE on the borrowing row

      unless borrowing.returned_at.nil?
        return Result.new(false, "This book has already been returned", nil)
      end

      book = Book.lock.find(borrowing.book_id)  # lock the book row too
      borrowing.update!(returned_at: Time.current)
      book.increment!(:available_copies)
    end

    Result.new(true, nil, borrowing)
  rescue ActiveRecord::RecordInvalid => e
    Result.new(false, e.message, nil)
  end
end
