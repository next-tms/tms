require 'rails_helper'

RSpec.describe('Broker::Shipments::Discussions') do
  subject { response }

  let(:current_user) { create(:root_broker_user).tap { |user| user.add_role(:dispatch) } }
  let(:path) { "/broker/shipments/#{shipment.load_id}/discussion" }
  let(:problem) { create(:problem, resolvable: shipment, title: 'Missing pickup') }
  let(:shipment) { create(:shipment) }

  before do
    create(:setting, key: 'mailing_address', value: create(:address))
    seed_settings
    sign_in(current_user)
  end

  describe 'GET /broker/shipments/:shipment_load_id/discussion' do
    before do
      create(:comment, body: 'Called the shipper', discussion_topic: problem.discussion_topic)
      get(path)
    end

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).to(include('Missing pickup', 'Called the shipper')) }

    context 'when the user cannot access the shipment' do
      let(:current_user) { create(:broker_user) }

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end
end
