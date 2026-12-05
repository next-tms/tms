require 'rails_helper'

RSpec.describe(Shipment::CreateRatesJob) do
  describe '.pool' do
    it { expect(described_class.pool).to(be_a(Concurrent::FixedThreadPool)) }
    it { expect(described_class.pool.max_length).to(eq(Concurrency.rate_threads)) }
  end

  describe '#perform' do
    let(:broker_carriers) { create_list(:broker_carrier, 2) }
    let(:cache) { ActiveSupport::Cache::MemoryStore.new }
    let(:fingerprint) { shipment.fingerprint }
    let(:latch) { Concurrent::CountDownLatch.new(broker_carriers.size) }
    let(:pending_key) { Shipment::RatesStream.pending_key(shipment, shipment.fingerprint, false) }
    let(:rates_stream) { instance_double(Shipment::RatesStream, broadcast: nil) }
    let(:shipment) { create(:shipment) }
    let(:waits) { Concurrent::Array.new }

    before do
      allow(Rails).to(receive(:cache).and_return(cache))
      allow(Shipment::RatesStream).to(receive(:new).and_return(rates_stream))
      allow(Shipment::RatesService).to(receive(:call)) do
        latch.count_down
        waits << latch.wait(1)
        []
      end

      cache.write(pending_key, true)
      described_class.perform_now(shipment, fingerprint, :broker, false, broker_carriers.map(&:id))
    end

    it { expect(Shipment::RatesStream).to(have_received(:new).with(shipment, :broker)) }
    it { expect(cache.exist?(pending_key)).to(be(false)) }
    it { expect(rates_stream).to(have_received(:broadcast).exactly(3).times) }
    it { expect(waits).to(eq([true, true])) }

    context 'with a stale fingerprint' do
      let(:fingerprint) { 'stale' }

      it { expect(Shipment::RatesStream).not_to(have_received(:new)) }
    end
  end
end
