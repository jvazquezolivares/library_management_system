class Borrowing < ApplicationRecord
  belongs_to :member, class_name: "User"
  belongs_to :book

  scope :active,  -> { where(returned_at: nil) }
  scope :overdue, -> { active.where("due_at < ?", Time.current) }

  def overdue?
    returned_at.nil? && due_at < Time.current
  end
end
