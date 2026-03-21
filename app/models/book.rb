class Book < ApplicationRecord
  has_many :borrowings, dependent: :restrict_with_error

  validates :title, :author, :genre, :isbn, presence: true
  validates :isbn, uniqueness: true
  validates :total_copies, numericality: { greater_than: 0, only_integer: true }
  validates :available_copies, numericality: { greater_than_or_equal_to: 0, only_integer: true }
end
