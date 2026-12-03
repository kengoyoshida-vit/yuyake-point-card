FactoryBot.define do
  factory :season do
    sequence(:name) { |n| "シーズン#{n}" }
    starts_on { Date.current.beginning_of_year }
    ends_on { Date.current.end_of_year }
  end
end
