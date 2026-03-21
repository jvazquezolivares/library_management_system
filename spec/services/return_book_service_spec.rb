require 'rails_helper'

RSpec.describe ReturnBookService do
  describe ".call" do
    context "happy path" do
      let(:borrowing) { create(:borrowing) }

      it "returns a successful result" do
        result = ReturnBookService.call(borrowing.id)
        expect(result.success?).to be true
      end

      it "sets returned_at on the borrowing" do
        before_call = Time.current
        ReturnBookService.call(borrowing.id)
        after_call = Time.current

        expect(borrowing.reload.returned_at).to be_between(before_call, after_call)
      end

      it "increments available_copies by 1" do
        expect { ReturnBookService.call(borrowing.id) }
          .to change { borrowing.book.reload.available_copies }.by(1)
      end

      it "returns the updated borrowing as data" do
        result = ReturnBookService.call(borrowing.id)
        expect(result.data).to be_a(Borrowing)
        expect(result.data.id).to eq(borrowing.id)
      end
    end

    context "when borrowing has already been returned" do
      let(:returned_borrowing) { create(:borrowing, :returned) }

      it "returns a failure result" do
        result = ReturnBookService.call(returned_borrowing.id)
        expect(result.success?).to be false
      end

      it "returns the correct error message" do
        result = ReturnBookService.call(returned_borrowing.id)
        expect(result.error).to eq("This book has already been returned")
      end

      it "does not change available_copies" do
        expect { ReturnBookService.call(returned_borrowing.id) }
          .not_to change { returned_borrowing.book.reload.available_copies }
      end
    end

    context "when borrowing is not found" do
      it "returns a failure result" do
        result = ReturnBookService.call(0)
        expect(result.success?).to be false
      end

      it "returns the correct error message" do
        result = ReturnBookService.call(0)
        expect(result.error).to eq("Borrowing not found")
      end
    end

    context "concurrent return of the same borrowing" do
      let(:borrowing) { create(:borrowing) }

      it "processes exactly one return and increments available_copies once" do
        original_copies = borrowing.book.available_copies

        threads = 3.times.map do
          Thread.new { ReturnBookService.call(borrowing.id) }
        end
        results = threads.map(&:value)

        successes = results.count(&:success?)
        expect(successes).to eq(1)
        expect(borrowing.book.reload.available_copies).to eq(original_copies + 1)
      end
    end
  end
end
