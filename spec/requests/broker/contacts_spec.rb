require 'rails_helper'

RSpec.describe('Broker::Contacts') do
  subject { response }

  let(:current_user) { create(:root_broker_user) }

  before do
    seed_settings
    create(:setting, key: 'robot_email', value: 'robot@example.com')
    sign_in(current_user)
  end

  describe 'GET /broker/contacts/:id' do
    let(:contact_id) { user.contact_id }

    before { get("/broker/contacts/#{contact_id}") }

    context 'when the user accepted the invitation' do
      let(:user) { create(:broker_user) }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(response.body).to(include('alert-success')) }
    end

    context 'when the user has not accepted the invitation' do
      let(:user) { create(:broker_user, :invited) }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(response.body).to(include('alert-warning')) }
    end

    context 'with a carrier account contact' do
      let(:broker_carrier) { create(:broker_carrier) }
      let(:contact_id) { create(:contact, companyable: broker_carrier).id }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(response.body).to(include("/broker/carriers/#{broker_carrier.carrier_id}/accounts/#{broker_carrier.id}")) }
    end

    context 'with a carrier contact' do
      let(:carrier) { create(:carrier) }
      let(:contact_id) { create(:contact, companyable: carrier).id }

      it { expect(response.body).to(include("/broker/carriers/#{carrier.id}\"")) }
    end

    context 'with a customer contact' do
      let(:broker_customer) { create(:broker_customer) }
      let(:contact_id) { create(:contact, companyable: broker_customer).id }

      it { expect(response.body).to(include("/broker/customers/#{broker_customer.id}\"")) }
    end
  end
end
