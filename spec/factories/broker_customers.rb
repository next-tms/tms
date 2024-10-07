FactoryBot.define do
  factory :broker_customer do
    customer { create(:customer) }
    office_address { create(:address) }
    primary_pickup_address { create(:address) }

    after(:build) { |record| record.receivables_contact = build(:contact, companyable: record) }

    trait :without_receivable_documents do
      requires_carrier_bol_on_receivables { false }
      requires_carrier_pod_on_receivables { false }
    end
  end
end
