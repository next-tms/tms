require 'rails_helper'

RSpec.describe(Shipment::Transponible) do
  let(:shipment) { create(:shipment) }

  describe '#find_shipment' do
    before do
      allow(TransponderService::FindShipment).to(receive(:call))
      shipment.find_shipment
    end

    it { expect(TransponderService::FindShipment).to(have_received(:call).with(shipment)) }
  end
end
