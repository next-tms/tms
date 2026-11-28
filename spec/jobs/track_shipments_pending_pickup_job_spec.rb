require 'rails_helper'

RSpec.describe(TrackShipmentsPendingPickupJob) do
  describe '#perform' do
    let!(:shipment) { create(:shipment, picked_up_at: nil) }

    before do
      create(:shipment)
      create(:shipment, picked_up_at: nil, pro: nil)
      described_class.perform_now
    end

    it { expect(Shipment::TrackManyJob).to(have_been_enqueued.with([shipment.id])) }
  end
end
