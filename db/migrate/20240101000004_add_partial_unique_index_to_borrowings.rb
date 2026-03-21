class AddPartialUniqueIndexToBorrowings < ActiveRecord::Migration[8.1]
  def change
    add_index :borrowings, [ :member_id, :book_id ], unique: true, where: "returned_at IS NULL", name: "borrowings_active_unique"
  end
end
