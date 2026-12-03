require 'rails_helper'

RSpec.describe(Shipment::RatesStream) do
  subject(:rates_stream) { described_class.new(shipment, :broker) }

  let(:broker_carrier) { create(:broker_carrier) }
  let(:cache) { ActiveSupport::Cache::MemoryStore.new }
  let(:fetch_and_create_rates_service) { instance_double(Shipment::FetchAndCreateRatesService, declared_freight_classes: [false]) }
  let(:shipment) { create(:shipment) }

  before do
    allow(Rails).to(receive(:cache).and_return(cache))
    allow(Shipment::FetchAndCreateRatesService).to(receive(:new).and_return(fetch_and_create_rates_service))
    allow(shipment).to(receive(:valid_broker_carriers_for_quotation).with(:broker).and_return(BrokerCarrier.where(id: broker_carrier.id)))
  end

  describe '.pending_key' do
    it { expect(described_class.pending_key(shipment, 'fingerprint', false)).to(eq([:rates_pending, shipment.id, 'fingerprint', false])) }
  end

  describe '#broadcast' do
    before do
      allow(RatesChannel).to(receive(:broadcast_stream_to))

      rates_stream.broadcast
    end

    it { expect(RatesChannel).to(have_received(:broadcast_stream_to).with(shipment, :rates, :broker, content: rates_stream.turbo_streams)) }
  end

  describe '#streamables' do
    it { expect(rates_stream.streamables).to(eq([shipment, :rates, :broker])) }
  end

  describe '#turbo_streams' do
    subject(:turbo_streams) { rates_stream.turbo_streams }

    let(:api_errors) { [{ message: 'Timed out' }] }
    let(:cheap_rate) { create(:rate, broker_carrier:, cost_cents: 100, declared_freight_classes: false, shipment:) }
    let(:errored_rate) { create(:rate, api_errors:, broker_carrier:, cost_cents: 0, declared_freight_classes: false, shipment:) }
    let(:expensive_rate) { create(:rate, broker_carrier:, cost_cents: 500, declared_freight_classes: false, shipment:) }
    let(:rate_ids) { turbo_streams.scan(/data-rate-id="(\d+)"/).flatten.map(&:to_i) }

    before do
      create(:rate, broker_carrier:, cost_cents: 300, declared_freight_classes: false, shipment:)
      shipment.update!(value_cents: shipment.value_cents + 100)
      create(:rate, cost_cents: 400, declared_freight_classes: false, shipment:)
      [cheap_rate, errored_rate, expensive_rate]
    end

    it { is_expected.to(include('action="update" target="rates_false"')) }
    it { is_expected.to(include('action="remove" target="rates_loading"')) }
    it { expect(rate_ids).to(eq([cheap_rate.id, expensive_rate.id, errored_rate.id])) }

    context 'when a rates job is pending' do
      before { cache.write(described_class.pending_key(shipment, shipment.fingerprint, false), true) }

      it { is_expected.not_to(include('rates_loading')) }
    end
  end
end
