require 'rails_helper'

RSpec.describe BookPolicy, type: :policy do
  subject(:policy) { described_class.new(user, book) }

  let(:book) { build(:book) }

  context "when user is a member" do
    let(:user) { build(:user, :member) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:destroy) }
  end

  context "when user is a librarian" do
    let(:user) { build(:user, :librarian) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }
    it { is_expected.to permit_action(:destroy) }
  end

  describe "Scope" do
    let(:user) { build(:user) }

    it "resolves to all books" do
      expect(described_class::Scope.new(user, Book).resolve).to eq(Book.all)
    end
  end
end
