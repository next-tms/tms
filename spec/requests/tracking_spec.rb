require 'rails_helper'

RSpec.describe('Tracking') do
  let(:shipment) { create(:shipment, broker_carrier: create(:broker_carrier), pro: nil) }

  before do
    create(:setting, key: 'mailing_address', value: create(:address))
    seed_settings
    create(:tracking_event, city: 'Fremont', shipment:)
    create(:tracking_event, :unapproved, city: 'Hayward', shipment:)
    create(:tracking_event, city: 'Oakland', public: false, shipment:)
  end

  describe 'GET /tracking' do
    before { get('/tracking', params: { load_id: shipment.load_id }) }

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).to(include('Fremont')) }
    it { expect(response.body).not_to(include('Hayward')) }
    it { expect(response.body).not_to(include('Oakland')) }
  end
end
