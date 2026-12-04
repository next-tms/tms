require 'rails_helper'

RSpec.describe(TransponderService::FetchDocument) do
  let(:parts) { [png_part] }
  let(:pdf_part) { { content_type: 'application/pdf', data_base64: Base64.encode64('pdf') } }
  let(:png_part) { { content_type: 'image/png', data_base64: Base64.encode64('png') } }
  let(:response) { { document: { parts: }, errors: [] } }
  let(:shipment) { create(:shipment) }

  before do
    allow(PDFService).to(receive(:convert).and_return('merged'))
    allow(TransponderService).to(receive(:query).and_return(response))
  end

  describe '.call' do
    subject { described_class.call(shipment, :pod) }

    it { is_expected.to(be(true)) }

    context 'when the document has no parts' do
      let(:response) { { document: nil, errors: [] } }

      it { is_expected.to(be(false)) }
    end
  end

  describe '#call' do
    subject { shipment.carrier_pod }

    before { described_class.new(shipment, :pod).call }

    it { is_expected.to(be_attached) }
    it { expect(PDFService).not_to(have_received(:convert)) }
    it { expect(shipment.carrier_pod.content_type).to(eq('image/png')) }
    it { expect(shipment.carrier_pod.download).to(eq('png')) }
    it { expect(shipment.carrier_pod.filename.to_s).to(eq("#{shipment.load_id} POD (Carrier).png")) }

    context 'when the document has no parts' do
      let(:response) { { document: nil, errors: [] } }

      it { is_expected.not_to(be_attached) }
    end

    context 'when the document has several parts' do
      let(:parts) { [png_part, pdf_part] }

      it { expect(PDFService).to(have_received(:convert).with(['png', '1.png'], ['pdf', '2.pdf'])) }
      it { expect(shipment.carrier_pod.content_type).to(eq('application/pdf')) }
      it { expect(shipment.carrier_pod.download).to(eq('merged')) }
      it { expect(shipment.carrier_pod.filename.to_s).to(eq("#{shipment.load_id} POD (Carrier).pdf")) }
    end
  end
end
