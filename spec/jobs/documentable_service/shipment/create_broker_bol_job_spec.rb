require 'rails_helper'

RSpec.describe(DocumentableService::Shipment::CreateBrokerBOLJob) do
  describe '.queue_name' do
    it { expect(described_class.queue_name).to(eq('high_priority')) }
  end

  describe '.render' do
    let(:shipment) { build(:shipment) }

    before { allow(PDFService::Renderer).to(receive(:call).with('shipments/documents_bol', locals: { shipment: }).and_return('%PDF-1.7')) }

    it { expect(described_class.render(shipment)).to(eq('%PDF-1.7')) }
  end

  describe '#perform' do
    let(:shipment) { create(:shipment) }

    context 'when Gotenberg fails' do
      before do
        allow(PDFService::Renderer).to(receive(:call).and_raise(Gotenberg::TransformError))
        described_class.perform_now(shipment)
      end

      it { expect(described_class).to(have_been_enqueued.with(shipment)) }
    end
  end
end
