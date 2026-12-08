require 'rails_helper'

RSpec.describe('Broker::Carriers') do
  let(:broker_carrier) { create(:broker_carrier, carrier:) }
  let(:carrier) { create(:carrier, name: 'Acme Freight') }
  let(:current_user) { create(:root_broker_user) }

  before do
    seed_settings
    create(:setting, key: 'mailing_address', value: create(:address))
    sign_in(current_user)
  end

  describe 'GET /broker/carriers' do
    before do
      broker_carrier
      create(:carrier, name: 'Unused Freight')
      get('/broker/carriers')
    end

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).to(include('Acme Freight')) }
    it { expect(response.body).to(include('Unused Freight')) }

    context 'when impersonating a customer' do
      before do
        post("/broker/users/#{create(:customer_user).id}/impersonate")
        get('/broker/carriers')
      end

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end

  describe 'GET /broker/carriers/:id' do
    before { get("/broker/carriers/#{broker_carrier.carrier_id}") }

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).to(include('Acme Freight')) }

    context 'when the carrier has no accounts' do
      before { get("/broker/carriers/#{create(:carrier).id}") }

      it { is_expected.to(have_http_status(:ok)) }
    end
  end

  describe 'GET /broker/carriers/new' do
    before { get('/broker/carriers/new') }

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).to(include('carrier[name]', 'carrier[transponder_id]', '26a6a0c0-2e95-4835-ad73-4a3c8bb38cdd')) }
    it { expect(response.body).not_to(include('broker_carrier[')) }

    context 'when the broker already added the API carrier' do
      before do
        create(:carrier, :saia)
        get('/broker/carriers/new')
      end

      it { expect(response.body).not_to(include('26a6a0c0-2e95-4835-ad73-4a3c8bb38cdd')) }
    end
  end

  describe 'POST /broker/carriers' do
    let(:created) { Carrier.order(:id).last }
    let(:saia_id) { '26a6a0c0-2e95-4835-ad73-4a3c8bb38cdd' }

    before { post('/broker/carriers', params: { carrier: carrier_params }) }

    context 'with a custom carrier' do
      let(:carrier_params) { { name: " Danny\u2019s  Trucking ", transponder_id: '' } }

      it { is_expected.to(redirect_to("/broker/carriers/#{created.id}/accounts/new")) }
      it { expect(created).to(have_attributes(name: "Danny's Trucking", transponder_id: nil)) }
    end

    context 'with a custom carrier name that differs from another only by case' do
      let(:carrier_params) { { name: carrier.name.upcase, transponder_id: '' } }

      it { is_expected.to(have_http_status(:unprocessable_content)) }
      it { expect(Carrier.where(name: carrier.name.upcase)).to(be_empty) }
    end

    context 'with an API carrier' do
      let(:carrier_params) { { name: 'Ignored', transponder_id: saia_id } }

      it { is_expected.to(redirect_to("/broker/carriers/#{created.id}/accounts/new")) }
      it { expect(created).to(have_attributes(name: 'Saia', transponder_id: saia_id)) }
    end

    context 'with an API carrier that the broker already added' do
      let(:carrier_params) { { name: '', transponder_id: create(:carrier, :saia).transponder_id } }

      it { is_expected.to(have_http_status(:unprocessable_content)) }
      it { expect(Carrier.where(transponder_id: saia_id).count).to(eq(1)) }
    end
  end
end
