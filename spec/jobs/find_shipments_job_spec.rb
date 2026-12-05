require 'rails_helper'

RSpec.describe(FindShipmentsJob) do
  describe '#perform' do
    let(:broker_carrier) { create(:broker_carrier, carrier:) }
    let(:carrier) { create(:carrier, :saia) }
    let!(:delivered_shipment) { create(:shipment, broker_carrier:, pro: nil) }
    let!(:delivering_shipment) { create(:shipment, broker_carrier:, delivered_at: nil, picked_up_at: 1.hour.ago, pro: nil) }
    let!(:shipment) { create(:shipment, broker_carrier:, dispatched_at: 1.day.ago, picked_up_at: nil, pickup_confirmation: nil, pro: nil) }
    let!(:shipment_with_pro) { create(:shipment, broker_carrier:, dispatched_at: 1.day.ago, picked_up_at: nil, pro: '12345678901') }
    let(:unsearchable_broker_carrier) { create(:broker_carrier, carrier:) }
    let!(:unsearchable_shipment) do
      create(:shipment, broker_carrier: unsearchable_broker_carrier, dispatched_at: 1.day.ago, picked_up_at: nil, pro: nil)
    end

    before do
      allow(BrokerCarrier).to(receive(:api_configured).and_return([broker_carrier, unsearchable_broker_carrier]))
      allow(unsearchable_broker_carrier).to(receive(:find_shipment_implemented?).and_return(false))
      described_class.perform_now
    end

    it { expect(FindShipmentJob).not_to(have_been_enqueued.with(delivered_shipment)) }
    it { expect(FindShipmentJob).to(have_been_enqueued.with(delivering_shipment)) }
    it { expect(FindShipmentJob).to(have_been_enqueued.with(shipment)) }
    it { expect(FindShipmentJob).not_to(have_been_enqueued.with(shipment_with_pro)) }
    it { expect(FindShipmentJob).not_to(have_been_enqueued.with(unsearchable_shipment)) }
  end
end
