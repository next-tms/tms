require 'rails_helper'

RSpec.describe(TrackShipmentsPendingDepartureJob) do
  describe '#perform' do
    let!(:shipment) { create(:shipment, delivered_at: nil, departed_origin_terminal_at: nil) }

    before do
      create(:shipment, delivered_at: nil)
      create(:shipment, delivered_at: nil, departed_origin_terminal_at: nil, pro: nil)
      described_class.perform_now
    end

    it { expect(Shipment::TrackManyJob).to(have_been_enqueued.with([shipment.id])) }
  end
end
