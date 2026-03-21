require 'rails_helper'

RSpec.describe ApplicationPolicy, type: :policy do
  subject(:policy) { described_class.new(user, record) }

  let(:user)   { build(:user) }
  let(:record) { double("record") }

  it { is_expected.to forbid_action(:index) }
  it { is_expected.to forbid_action(:show) }
  it { is_expected.to forbid_action(:create) }
  it { is_expected.to forbid_action(:update) }
  it { is_expected.to forbid_action(:destroy) }

  describe "Scope" do
    it "raises NotImplementedError" do
      scope = ApplicationPolicy::Scope.new(user, double("scope"))
      expect { scope.resolve }.to raise_error(NotImplementedError)
    end
  end
end
