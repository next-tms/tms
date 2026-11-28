require 'rails_helper'

RSpec.describe(Problem) do
  it_behaves_like 'discussable_topic'

  describe '#eligible_discussable_contacts' do
    subject { problem.eligible_discussable_contacts }

    let(:broker_contact) { create(:contact, companyable: nil) }
    let(:customer_contact) { create(:contact, companyable: create(:broker_customer)) }
    let(:problem) { create(:problem) }

    before do
      problem.discussion.subscriptions.create!(contact: broker_contact)
      problem.discussion.subscriptions.create!(contact: customer_contact)
    end

    it { is_expected.to(include(broker_contact)) }
    it { is_expected.not_to(include(customer_contact)) }
  end
end
