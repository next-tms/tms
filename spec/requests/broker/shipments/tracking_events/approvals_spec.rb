require 'rails_helper'

RSpec.describe('Broker::Shipments::TrackingEvents::Approvals') do
  let(:current_user) { create(:broker_user).tap { |user| user.add_role(:dispatch) } }
  let(:shipment) { create(:shipment, broker_carrier: create(:broker_carrier), picked_up_at: nil) }
  let(:tracking_event) { create(:tracking_event, :unapproved, event_code: 'picked_up', shipment:) }

  before do
    create(:setting, key: 'mailing_address', value: create(:address))
    seed_settings
    sign_in(current_user)
  end

  describe 'POST /broker/shipments/:shipment_load_id/tracking/:tracking_event_id/approval' do
    before { post("/broker/shipments/#{shipment.load_id}/tracking/#{tracking_event.id}/approval") }

    it { is_expected.to(redirect_to("/broker/shipments/#{shipment.load_id}/tracking")) }
    it { expect(flash[:notice]).to(be_present) }
    it { expect(tracking_event.reload.approved_by).to(eq(current_user)) }
    it { expect(shipment.reload.picked_up_at).to(eq(tracking_event.reload.at)) }

    context 'when the tracking event is already approved' do
      let(:tracking_event) { create(:tracking_event, shipment:) }

      it { is_expected.to(have_http_status(:not_found)) }
    end

    context 'when the user cannot approve the tracking event' do
      let(:current_user) { create(:broker_user).tap { |user| user.add_role(:accounts_payable) } }

      it { expect(tracking_event.reload).not_to(be_approved) }
    end
  end
end
