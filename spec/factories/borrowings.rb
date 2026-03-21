FactoryBot.define do
  factory :borrowing do
    association :member, factory: [ :user, :member ]
    association :book
    borrowed_at { Time.current }
    due_at      { 14.days.from_now }
    returned_at { nil }

    trait :returned do
      returned_at { Time.current }
    end

    trait :overdue do
      borrowed_at { 20.days.ago }
      due_at      { 6.days.ago }
    end
  end
end
