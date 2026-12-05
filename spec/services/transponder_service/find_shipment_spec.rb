require 'rails_helper'

RSpec.describe(TransponderService::FindShipment) do
  let(:response) { { errors: [], result: { tracking_number: '12345678901' } } }
  let(:shipment) { create(:shipment, pro: nil) }

  before { allow(TransponderService).to(receive(:query).and_return(response)) }

  describe '.call' do
    subject { described_class.call(shipment) }

    it { is_expected.to(be(true)) }

    context 'with a PRO' do
      before { described_class.call(shipment) }

      it { expect(TransponderService).to(have_received(:query).with(:find_shipment, shipment.broker_carrier, shipment)) }
      it { expect(shipment.reload.pro).to(eq('12345678901')) }
    end

    context 'when Transponder finds no shipment' do
      let(:response) { { errors: [{ message: 'Not found', extensions: { code: 'NOT_FOUND' } }] } }

      it { is_expected.to(be(false)) }
    end

    context 'when several shipments match' do
      let(:response) { { candidates: [{ tracking_number: '1' }, { tracking_number: '2' }], errors: [], result: nil } }

      it { is_expected.to(be(false)) }
    end

    context 'without a Shipment' do
      subject(:call) { described_class.call(nil) }

      it { expect { call }.to(raise_error(ArgumentError)) }
    end
  end
end
