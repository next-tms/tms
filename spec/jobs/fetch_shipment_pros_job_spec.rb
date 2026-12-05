require 'rails_helper'

RSpec.describe(FetchShipmentProsJob) do
  describe '#perform' do
    let(:broker_carrier) { create(:broker_carrier, carrier:) }
    let(:carrier) { create(:carrier, :saia) }
    let(:searchable_broker_carrier) { create(:broker_carrier, carrier:) }
    let!(:confirmed_delivering_shipment) do
      create(:shipment, broker_carrier:, delivered_at: nil, picked_up_at: 1.hour.ago, pickup_confirmation: '123', pro: nil)
    end
    let!(:confirmed_delivering_shipment_with_pro) do
      create(:shipment, broker_carrier:, delivered_at: nil, picked_up_at: 1.hour.ago, pickup_confirmation: '123', pro: '12345678901')
    end
    let!(:searchable_delivered_shipment) do
      create(:shipment, broker_carrier: searchable_broker_carrier, pickup_confirmation: nil, pro: nil)
    end
    let!(:searchable_shipment) do
      create(
        :shipment,
        broker_carrier: searchable_broker_carrier,
        dispatched_at: 1.day.ago,
        picked_up_at: nil,
        pickup_confirmation: nil,
        pro: nil
      )
    end
    let!(:searchable_shipment_with_pro) do
      create(:shipment, broker_carrier: searchable_broker_carrier, dispatched_at: 1.day.ago, picked_up_at: nil, pro: '12345678901')
    end
    let!(:shipment) do
      create(:shipment, broker_carrier:, dispatched_at: 1.day.ago, picked_up_at: nil, pickup_confirmation: '123', pro: nil)
    end
    let!(:unconfirmed_shipment) do
      create(:shipment, broker_carrier:, dispatched_at: 1.day.ago, picked_up_at: nil, pickup_confirmation: nil, pro: nil)
    end

    before do
      allow(BrokerCarrier).to(receive(:api_configured).and_return([broker_carrier, searchable_broker_carrier]))
      allow(broker_carrier).to(receive(:automatically_find_shipment?).and_return(false))
      described_class.perform_now
    end

    it { expect(FetchShipmentProJob).to(have_been_enqueued.with(confirmed_delivering_shipment)) }
    it { expect(FetchShipmentProJob).not_to(have_been_enqueued.with(confirmed_delivering_shipment_with_pro)) }
    it { expect(FetchShipmentProJob).to(have_been_enqueued.with(shipment)) }
    it { expect(FetchShipmentProJob).not_to(have_been_enqueued.with(searchable_delivered_shipment)) }
    it { expect(FetchShipmentProJob).to(have_been_enqueued.with(searchable_shipment)) }
    it { expect(FetchShipmentProJob).not_to(have_been_enqueued.with(searchable_shipment_with_pro)) }
    it { expect(FetchShipmentProJob).not_to(have_been_enqueued.with(unconfirmed_shipment)) }
  end
end
