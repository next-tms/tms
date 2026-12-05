require 'rails_helper'

RSpec.describe(Shipment::Transponible) do
  let(:broker_carrier) { create(:broker_carrier, carrier:) }
  let(:carrier) { create(:carrier, :saia) }
  let(:shipment) { create(:shipment, broker_carrier:, pro: nil) }

  describe '#fetch_pro' do
    before do
      allow(TransponderService::FetchPro).to(receive(:call))
      allow(TransponderService::FindShipment).to(receive(:call))
      shipment.fetch_pro
    end

    it { expect(TransponderService::FindShipment).to(have_received(:call).with(shipment)) }
    it { expect(TransponderService::FetchPro).not_to(have_received(:call)) }

    context 'when the carrier does not implement search' do
      let(:carrier) { create(:carrier, :tql) }

      it { expect(TransponderService::FetchPro).to(have_received(:call).with(shipment)) }
      it { expect(TransponderService::FindShipment).not_to(have_received(:call)) }
    end
  end
end
