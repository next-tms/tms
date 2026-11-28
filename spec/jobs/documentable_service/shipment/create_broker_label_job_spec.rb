require 'rails_helper'

RSpec.describe(DocumentableService::Shipment::CreateBrokerLabelJob) do
  describe '.render' do
    let(:pro) { nil }
    let(:shipment) { create(:shipment, items: [build(:item, packaging: create(:packaging, name: 'pallet'), quantity: 2)], pro:) }

    it { expect(described_class.render(shipment)).to(start_with('%PDF')) }

    context 'when the shipment has a tracking number' do
      let(:pro) { '12345678901' }

      before do
        allow(Prawn::Labels).to(receive(:generate))
        described_class.render(shipment)
      end

      it { expect(Prawn::Labels).to(have_received(:generate).with(anything, all(include("#{I18n.t('documents.shipment.pro', locale: :en)}: #{pro}")), anything)) }
    end
  end
end
