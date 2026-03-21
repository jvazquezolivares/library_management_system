# Members can borrow; librarians can return.
# Scope isolates members to their own records; librarians see all.
class BorrowingPolicy < ApplicationPolicy
  def index? = user.present?
  def show?  = user.present?

  def create?  = user&.member?
  def return?  = user&.librarian?

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.librarian?
        scope.all
      else
        scope.where(member_id: user.id)
      end
    end
  end
end
