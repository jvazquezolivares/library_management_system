require 'rails_helper'

RSpec.describe User, type: :model do
  describe "validations" do
    describe "email" do
      it "is invalid without an email" do
        user = build(:user, email: nil)
        expect(user).not_to be_valid
        expect(user.errors[:email]).to include("can't be blank")
      end

      it "is invalid with a duplicate email (case-insensitive)" do
        create(:user, email: "test@example.com")
        user = build(:user, email: "TEST@EXAMPLE.COM")
        expect(user).not_to be_valid
        expect(user.errors[:email]).to be_present
      end

      it "is invalid with a badly formatted email" do
        user = build(:user, email: "not-an-email")
        expect(user).not_to be_valid
        expect(user.errors[:email]).to include("is invalid")
      end

      it "is valid with a properly formatted email" do
        user = build(:user, email: "valid@example.com")
        expect(user).to be_valid
      end
    end

    describe "password" do
      it "is invalid when password is 7 characters" do
        user = build(:user, password: "short12")
        expect(user).not_to be_valid
        expect(user.errors[:password]).to be_present
      end

      it "is valid when password is 8 characters" do
        user = build(:user, password: "exactly8")
        expect(user).to be_valid
      end
    end

    describe "user_type" do
      it "is invalid without a user_type" do
        user = build(:user, user_type: nil)
        expect(user).not_to be_valid
        expect(user.errors[:user_type]).to be_present
      end

      it "accepts :member as a valid user_type" do
        user = build(:user, :member)
        expect(user).to be_valid
      end

      it "accepts :librarian as a valid user_type" do
        user = build(:user, :librarian)
        expect(user).to be_valid
      end
    end
  end

  describe "enum" do
    it "responds to member? predicate" do
      user = build(:user, :member)
      expect(user.member?).to be true
      expect(user.librarian?).to be false
    end

    it "responds to librarian? predicate" do
      user = build(:user, :librarian)
      expect(user.librarian?).to be true
      expect(user.member?).to be false
    end
  end

  describe "associations" do
    it "has many borrowings" do
      user = create(:user, :member)
      borrowing = create(:borrowing, member: user)
      expect(user.borrowings).to include(borrowing)
    end
  end
end
