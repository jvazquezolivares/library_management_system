require 'rails_helper'

RSpec.describe BorrowingPolicy, type: :policy do
  subject(:policy) { described_class.new(user, borrowing) }

  let(:borrowing) { build(:borrowing) }

  context "when user is a member" do
    let(:user) { build(:user, :member) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to forbid_action(:return) }
  end

  context "when user is a librarian" do
    let(:user) { build(:user, :librarian) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to permit_action(:return) }
  end

  describe "Scope" do
    subject(:scope) { described_class::Scope.new(user, Borrowing).resolve }

    context "when user is a librarian" do
      let(:user) { create(:user, :librarian) }

      it "resolves to all borrowings" do
        expect(scope).to eq(Borrowing.all)
      end
    end

    context "when user is a member" do
      let(:user)       { create(:user, :member) }
      let(:other_user) { create(:user, :member) }

      before do
        book1 = create(:book, available_copies: 2)
        book2 = create(:book, available_copies: 2)
        create(:borrowing, member: user,       book: book1)
        create(:borrowing, member: other_user, book: book2)
      end

      it "resolves to only the member's own borrowings" do
        expect(scope).to all(have_attributes(member_id: user.id))
      end

      it "excludes other members' borrowings" do
        expect(scope.map(&:member_id)).not_to include(other_user.id)
      end
    end
  end
end
