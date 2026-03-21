# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2024_01_01_000005) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "books", force: :cascade do |t|
    t.string "author", null: false
    t.integer "available_copies", null: false
    t.datetime "created_at", null: false
    t.string "genre", null: false
    t.string "image_url"
    t.string "isbn", null: false
    t.string "title", null: false
    t.integer "total_copies", null: false
    t.datetime "updated_at", null: false
    t.index ["isbn"], name: "index_books_on_isbn", unique: true
    t.check_constraint "available_copies >= 0", name: "books_available_copies_gte"
    t.check_constraint "total_copies > 0", name: "books_total_copies_pos"
  end

  create_table "borrowings", force: :cascade do |t|
    t.bigint "book_id", null: false
    t.datetime "borrowed_at", null: false
    t.datetime "created_at", null: false
    t.datetime "due_at", null: false
    t.bigint "member_id", null: false
    t.datetime "returned_at"
    t.datetime "updated_at", null: false
    t.index ["member_id", "book_id"], name: "borrowings_active_unique", unique: true, where: "(returned_at IS NULL)"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "encrypted_password", null: false
    t.string "jti", null: false
    t.datetime "updated_at", null: false
    t.integer "user_type", default: 0, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["jti"], name: "index_users_on_jti", unique: true
  end

  add_foreign_key "borrowings", "books"
  add_foreign_key "borrowings", "users", column: "member_id"
end
