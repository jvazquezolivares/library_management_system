require 'rails_helper'

RSpec.describe Borrowing, type: :model do
  describe "associations" do
    it "belongs to a member (User)" do
      borrowing = create(:borrowing)
      expect(borrowing.member).to be_a(User)
    end

    it "belongs to a book" do
      borrowing = create(:borrowing)
      expect(borrowing.book).to be_a(Book)
    end
  end

  describe "scopes" do
    describe ".active" do
      it "returns borrowings where returned_at is nil" do
        active = create(:borrowing)
        returned = create(:borrowing, :returned)

        expect(Borrowing.active).to include(active)
        expect(Borrowing.active).not_to include(returned)
      end
    end

    describe ".overdue" do
      it "returns active borrowings where due_at is in the past" do
        overdue = create(:borrowing, :overdue)
        active  = create(:borrowing)
        returned_overdue = create(:borrowing, :overdue, :returned)

        expect(Borrowing.overdue).to include(overdue)
        expect(Borrowing.overdue).not_to include(active)
        expect(Borrowing.overdue).not_to include(returned_overdue)
      end
    end
  end

  describe "#overdue?" do
    it "returns true when not returned and due_at is in the past" do
      borrowing = create(:borrowing, :overdue)
      expect(borrowing.overdue?).to be true
    end

    it "returns false when not returned but due_at is in the future" do
      borrowing = create(:borrowing)
      expect(borrowing.overdue?).to be false
    end

    it "returns false when returned even if due_at is in the past" do
      borrowing = create(:borrowing, :overdue, :returned)
      expect(borrowing.overdue?).to be false
    end
  end
end
