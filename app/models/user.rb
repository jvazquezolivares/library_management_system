class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable, :registerable,
         :jwt_authenticatable, jwt_revocation_strategy: self

  enum :user_type, { member: 0, librarian: 1 }

  has_many :borrowings, foreign_key: :member_id, dependent: :restrict_with_error

  validates :email, presence: true, uniqueness: { case_sensitive: false },
                    format: { with: /\A[^@\s]+@[^@\s]+\z/, message: "is invalid" }
  validates :password, length: { minimum: 8 }, if: :password_required?
  validates :user_type, presence: true

  private

  def password_required?
    !persisted? || !password.nil? || !password_confirmation.nil?
  end
end
