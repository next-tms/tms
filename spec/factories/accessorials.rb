FactoryBot.define do
  factory :accessorial do
    broker_only { false }
    sequence(:code) { |number| "CODE#{number}" }
    fee { false }
    sequence(:name) { |number| "Accessorial #{number}" }
  end
end
