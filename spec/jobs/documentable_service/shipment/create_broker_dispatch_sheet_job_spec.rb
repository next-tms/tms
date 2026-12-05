require 'rails_helper'

RSpec.describe(DocumentableService::Shipment::CreateBrokerDispatchSheetJob) do
  describe '.queue_name' do
    it { expect(described_class.queue_name).to(eq('high_priority')) }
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
