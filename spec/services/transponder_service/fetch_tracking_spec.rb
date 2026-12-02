require 'rails_helper'

RSpec.describe(TransponderService::FetchTracking) do
  describe '.call' do
    let(:automatically_update_shipment_tracking_based_on_carrier_apis) { true }
    let(:shipment) { create(:shipment, broker_carrier: create(:broker_carrier), picked_up_at: nil) }
    let(:tracking_event) { shipment.tracking_events.sole }
    let(:transponder_tracking) do
      {
        events: [
          {
            code: 'PICKED_UP',
            date_time: { iso8601: '2026-11-28T10:30:00-08:00', time_zone: 'America/Los_Angeles' },
            location: { city: 'Fremont', country: { alpha2: 'US' }, region_abbreviation: 'CA' }
          }
        ],
        request: 'request',
        response: 'response'
      }
    end

    before do
      create(
        :setting,
        key: 'automatically_update_shipment_tracking_based_on_carrier_apis',
        value: automatically_update_shipment_tracking_based_on_carrier_apis
      )
      allow(TransponderService).to(receive(:query).and_return(transponder_tracking))
      described_class.call(shipment)
    end

    it { expect(tracking_event).to(be_approved) }
    it { expect(tracking_event.approved_by).to(be_nil) }
    it { expect(shipment.reload.picked_up_at).to(eq(tracking_event.at)) }

    context 'when tracking events are not automatically approved' do
      let(:automatically_update_shipment_tracking_based_on_carrier_apis) { false }

      it { expect(tracking_event).not_to(be_approved) }
      it { expect(shipment.reload.picked_up_at).to(be_nil) }
    end
  end
end
