FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }
    user_type { :member }

    trait :member do
      user_type { :member }
    end

    trait :librarian do
      user_type { :librarian }
    end
  end
end
