require 'rails_helper'

RSpec.describe(FetchShipmentProJob) do
  describe '#perform' do
    let(:pro) { '123' }
    let(:shipment) { create(:shipment, pro:) }

    before do
      allow(shipment).to(receive(:fetch_pro))
      described_class.perform_now(shipment)
    end

    it { expect(shipment).to(have_received(:fetch_pro)) }
    it { expect(Shipment::TrackJob).to(have_been_enqueued.with(shipment)) }

    context 'without a PRO' do
      let(:pro) { nil }

      it { expect(Shipment::TrackJob).not_to(have_been_enqueued) }
    end
  end
end
