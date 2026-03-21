require 'rails_helper'

RSpec.describe Book, type: :model do
  describe "validations" do
    it "is invalid without a title" do
      book = build(:book, title: nil)
      expect(book).not_to be_valid
      expect(book.errors[:title]).to be_present
    end

    it "is invalid without an author" do
      book = build(:book, author: nil)
      expect(book).not_to be_valid
      expect(book.errors[:author]).to be_present
    end

    it "is invalid without a genre" do
      book = build(:book, genre: nil)
      expect(book).not_to be_valid
      expect(book.errors[:genre]).to be_present
    end

    it "is invalid without an isbn" do
      book = build(:book, isbn: nil)
      expect(book).not_to be_valid
      expect(book.errors[:isbn]).to be_present
    end

    it "is invalid with a duplicate isbn" do
      create(:book, isbn: "978-0000000001")
      book = build(:book, isbn: "978-0000000001")
      expect(book).not_to be_valid
      expect(book.errors[:isbn]).to be_present
    end

    it "is invalid when total_copies is 0" do
      book = build(:book, total_copies: 0)
      expect(book).not_to be_valid
      expect(book.errors[:total_copies]).to be_present
    end

    it "is invalid when total_copies is negative" do
      book = build(:book, total_copies: -1)
      expect(book).not_to be_valid
      expect(book.errors[:total_copies]).to be_present
    end

    it "is invalid when available_copies is negative" do
      book = build(:book, available_copies: -1)
      expect(book).not_to be_valid
      expect(book.errors[:available_copies]).to be_present
    end

    it "is valid when available_copies is 0" do
      book = build(:book, available_copies: 0)
      expect(book).to be_valid
    end
  end

  describe "associations" do
    it "has many borrowings" do
      book = create(:book)
      borrowing = create(:borrowing, book: book)
      expect(book.borrowings).to include(borrowing)
    end
  end

  describe "dependent: :restrict_with_error" do
    it "does not destroy a book that has active borrowings and adds an error" do
      book = create(:book)
      create(:borrowing, book: book)

      result = book.destroy
      expect(result).to be_falsey
      expect(book.errors).not_to be_empty
      expect(book).to be_persisted
    end

    it "destroys a book with no borrowings" do
      book = create(:book)
      expect { book.destroy }.to change(Book, :count).by(-1)
    end
  end
end
