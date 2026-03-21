require 'rails_helper'
require 'concurrent'

RSpec.describe BorrowBookService do
  let(:member) { create(:user, :member) }
  let(:book)   { create(:book) }

  describe ".call" do
    context "happy path" do
      it "returns a successful result" do
        result = BorrowBookService.call(member, book.id)
        expect(result.success?).to be true
      end

      it "creates a borrowing with correct borrowed_at and due_at" do
        before_call = Time.current
        result = BorrowBookService.call(member, book.id)
        after_call = Time.current
        borrowing = result.data

        expect(borrowing.borrowed_at).to be_between(before_call, after_call)
        expect(borrowing.due_at).to be_within(5.seconds).of(14.days.from_now)
      end

      it "decrements available_copies by 1" do
        expect { BorrowBookService.call(member, book.id) }
          .to change { book.reload.available_copies }.by(-1)
      end

      it "returns the created borrowing as data" do
        result = BorrowBookService.call(member, book.id)
        expect(result.data).to be_a(Borrowing)
        expect(result.data.member).to eq(member)
        expect(result.data.book).to eq(book)
      end
    end

    context "when book is unavailable (available_copies: 0)" do
      let(:unavailable_book) { create(:book, available_copies: 0, total_copies: 1) }

      it "returns a failure result" do
        result = BorrowBookService.call(member, unavailable_book.id)
        expect(result.success?).to be false
      end

      it "returns the correct error message" do
        result = BorrowBookService.call(member, unavailable_book.id)
        expect(result.error).to eq("Book is not available. 0 copies available")
      end

      it "does not create a borrowing" do
        expect { BorrowBookService.call(member, unavailable_book.id) }
          .not_to change(Borrowing, :count)
      end
    end

    context "when member already has an active borrowing for the same book" do
      before { BorrowBookService.call(member, book.id) }

      it "returns a failure result" do
        result = BorrowBookService.call(member, book.id)
        expect(result.success?).to be false
      end

      it "returns the correct error message" do
        result = BorrowBookService.call(member, book.id)
        expect(result.error).to eq("You already have this book borrowed")
      end

      it "does not create a second borrowing" do
        expect { BorrowBookService.call(member, book.id) }
          .not_to change(Borrowing, :count)
      end
    end

    context "when book is not found" do
      it "returns a failure result" do
        result = BorrowBookService.call(member, 0)
        expect(result.success?).to be false
      end

      it "returns the correct error message" do
        result = BorrowBookService.call(member, 0)
        expect(result.error).to eq("Book not found")
      end
    end

    context "concurrent borrow of the last copy" do
      let(:last_copy_book) { create(:book, available_copies: 1, total_copies: 1) }
      let(:member2)        { create(:user, :member) }

      it "allows the first borrow and rejects the second" do
        first_result  = BorrowBookService.call(member,  last_copy_book.id)
        second_result = BorrowBookService.call(member2, last_copy_book.id)

        expect(first_result.success?).to be true
        expect(second_result.success?).to be false
        expect(second_result.error).to eq("Book is not available. 0 copies available")
      end

      it "never decrements available_copies below zero under concurrent access" do
        members = Array.new(5) { create(:user, :member) }
        threads = members.map do |m|
          Thread.new { BorrowBookService.call(m, last_copy_book.id) }
        end
        results = threads.map(&:value)

        successes = results.count(&:success?)
        expect(successes).to eq(1)
        expect(last_copy_book.reload.available_copies).to eq(0)
      end
    end

    context "concurrent duplicate borrow by the same member" do
      it "creates exactly one borrowing even when called concurrently" do
        barrier = Concurrent::CyclicBarrier.new(2) rescue nil

        threads = 2.times.map do
          Thread.new do
            barrier&.wait
            BorrowBookService.call(member, book.id)
          end
        end
        results = threads.map(&:value)

        successes = results.count(&:success?)
        expect(successes).to eq(1)
        expect(Borrowing.active.where(member_id: member.id, book_id: book.id).count).to eq(1)
      end
    end
  end
end
