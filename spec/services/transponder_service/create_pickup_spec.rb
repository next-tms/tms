require 'rails_helper'

RSpec.describe(TransponderService::CreatePickup) do
  let(:errors) { [] }
  let(:labels) { [] }
  let(:pickup) { create(:pickup) }
  let(:pickup_number) { 'PU123' }
  let(:response) { { errors:, labels:, pickup_number:, request: { body: 'request' }, response: { body: 'response' } } }

  before do
    allow(PDFService).to(receive(:merge).and_return(StringIO.new('merged')))
    allow(TransponderService).to(receive(:mutate).and_return(response))
  end

  describe '.call' do
    subject { described_class.call(pickup) }

    it { is_expected.to(be(true)) }

    context 'when the carrier returns errors' do
      let(:errors) { [{ extensions: { code: 'API_ERROR' }, message: 'Pickup not available' }] }
      let(:pickup_number) { nil }

      it { is_expected.to(be(false)) }
    end

    context 'when the carrier returns no pickup number' do
      let(:pickup_number) { nil }

      it { is_expected.to(be(false)) }
    end
  end

  describe '#call' do
    subject { pickup.reload }

    before { described_class.new(pickup).call }

    it { is_expected.to(be_confirmed) }
    it { is_expected.to(be_successful) }
    it { expect(pickup.reload.api_request).to(eq({ body: 'request' }.to_json)) }
    it { expect(pickup.reload.api_response).to(eq({ body: 'response' }.to_json)) }
    it { expect(pickup.reload.pickup_confirmation).to(eq('PU123')) }
    it { expect(pickup.shipment.carrier_label).not_to(be_attached) }

    context 'when the carrier returns errors' do
      let(:errors) { [{ extensions: { code: 'API_ERROR' }, message: 'Pickup not available' }] }
      let(:pickup_number) { nil }

      it { is_expected.to(be_errored) }
      it { is_expected.to(be_pending) }
      it { expect(pickup.reload.api_errors).to(eq([{ 'extensions' => { 'code' => 'API_ERROR' }, 'message' => 'Pickup not available' }])) }
    end

    context 'when the carrier returns labels' do
      let(:labels) { [{ data: Base64.encode64('label') }] }

      it { expect(PDFService).to(have_received(:merge)) }
      it { expect(pickup.shipment.carrier_label).to(be_attached) }
      it { expect(pickup.shipment.carrier_label.filename.to_s).to(eq("#{pickup.shipment.load_id} Labels.pdf")) }
    end
  end
end
