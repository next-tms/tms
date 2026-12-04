require 'rails_helper'

RSpec.describe(DocumentableService::Shipment::CreateBrokerLabelJob) do
  describe '.queue_name' do
    it { expect(described_class.queue_name).to(eq('high_priority')) }
  end

  describe '.render' do
    let(:items) { [build(:item, packaging_code: 'pallet', quantity: 2)] }
    let(:pro) { nil }
    let(:shipment) { create(:shipment, items:, pro:) }

    it { expect(described_class.render(shipment)).to(start_with('%PDF')) }

    context 'with one packaging' do
      before do
        allow(Prawn::Labels).to(receive(:generate))
        described_class.render(shipment)
      end

      it { expect(Prawn::Labels).to(have_received(:generate).with(anything, include(a_string_including('Pallet 1 of 2')), anything)) }
    end

    context 'with several packagings' do
      let(:items) { [build(:item, packaging_code: 'pallet', quantity: 1), build(:item, packaging_code: 'box', quantity: 1)] }

      before do
        allow(Prawn::Labels).to(receive(:generate))
        described_class.render(shipment)
      end

      it { expect(Prawn::Labels).to(have_received(:generate).with(anything, include(a_string_including('Piece 1 of 2')), anything)) }
    end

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
