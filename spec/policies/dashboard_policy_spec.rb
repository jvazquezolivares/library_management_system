require 'rails_helper'

RSpec.describe DashboardPolicy, type: :policy do
  subject(:policy) { described_class.new(user, :dashboard) }

  context "when user is a member" do
    let(:user) { build(:user, :member) }

    it { is_expected.to permit_action(:member_dashboard) }
    it { is_expected.to forbid_action(:librarian_dashboard) }
  end

  context "when user is a librarian" do
    let(:user) { build(:user, :librarian) }

    it { is_expected.to forbid_action(:member_dashboard) }
    it { is_expected.to permit_action(:librarian_dashboard) }
  end
end
