require 'rails_helper'

RSpec.describe(TransponderService::Input::FindShipment) do
  subject(:input) { described_class.call(shipment) }

  let(:shipment) do
    create(
      :shipment,
      bol: '68408',
      customer_reference: '26837',
      delivered_at: nil,
      picked_up_at: nil,
      pickup_confirmation: '',
      pickup_on: Date.new(2026, 11, 17),
      shipper_bol: nil,
      shipper_reference: '2087007'
    )
  end

  describe '.call' do
    let(:references) do
      { 'bolNumber' => ['68408'], 'orderNumber' => ['2087007'], 'poNumber' => ['26837'], 'unlabeled' => [shipment.load_id.to_s] }
    end

    it { is_expected.to(include('pickupOn' => '2026-11-17', 'references' => references)) }
    it { is_expected.not_to(include('deliveredOn')) }
    it { expect(input['destination']).to(include('postalCode' => shipment.receiver_address.zip_code)) }
    it { expect(input['origin']).to(include('postalCode' => shipment.shipper_address.zip_code)) }
    it { expect(input['origin']).not_to(include('contact')) }

    context 'when the shipment is picked up and delivered' do
      before { shipment.update!(delivered_at: Time.zone.local(2026, 11, 20, 10), picked_up_at: Time.zone.local(2026, 11, 18, 10)) }

      it { is_expected.to(include('deliveredOn' => '2026-11-20', 'pickupOn' => '2026-11-18')) }
    end

    context 'with a pickup confirmation' do
      before { shipment.update!(pickup_confirmation: 'P123') }

      it { expect(input['references']).to(include('pickupNumber' => ['P123'])) }
    end

    context 'with items' do
      before { allow(shipment).to(receive(:total_weight).and_return(500)) }

      it { is_expected.to(include('weight' => { 'amount' => 500, 'unit' => 'lb' })) }
    end

    context 'without items' do
      before { allow(shipment).to(receive(:total_weight).and_return(0)) }

      it { is_expected.not_to(include('weight')) }
    end
  end
end
