# Any authenticated user can read books.
# Only librarians can create, update, or destroy them.
class BookPolicy < ApplicationPolicy
  def index?  = user.present?
  def show?   = user.present?

  def create?  = user&.librarian?
  def update?  = user&.librarian?
  def destroy? = user&.librarian?

  class Scope < ApplicationPolicy::Scope
    def resolve = scope.all
  end
end
