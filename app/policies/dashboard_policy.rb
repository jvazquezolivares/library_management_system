# Each dashboard is role-gated: members and librarians see only their own view.
class DashboardPolicy < ApplicationPolicy
  def member_dashboard?    = user&.member?
  def librarian_dashboard? = user&.librarian?
end
