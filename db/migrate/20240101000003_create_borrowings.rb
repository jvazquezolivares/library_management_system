class CreateBorrowings < ActiveRecord::Migration[8.1]
  def change
    create_table :borrowings do |t|
      t.bigint :member_id, null: false
      t.bigint :book_id, null: false
      t.datetime :borrowed_at, null: false
      t.datetime :due_at, null: false
      t.datetime :returned_at

      t.timestamps
    end

    add_foreign_key :borrowings, :users, column: :member_id
    add_foreign_key :borrowings, :books
  end
end
