FactoryBot.define do
  factory :comment do
    association :contact

    body { Faker::Lorem.sentence }
    discussion_topic { association(:problem).discussion_topic }
  end
end
