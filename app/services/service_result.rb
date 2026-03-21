# ServiceResult module
#
# Provides a shared Result value object used by all service objects in this
# application. Centralising it here avoids duplication and ensures every
# service returns a consistent shape that controllers and specs can rely on.
#
# Usage:
#   result = SomeService.call(...)
#   if result.success?
#     render json: result.data
#   else
#     render json: { error: result.error }, status: :unprocessable_entity
#   end
#
# Fields:
#   success? (Boolean) – true when the operation completed without errors
#   error    (String)  – human-readable failure reason; nil on success
#   data     (Object)  – the primary return value (e.g. a Borrowing record); nil on failure
module ServiceResult
  Result = Struct.new(:success?, :error, :data)
end
