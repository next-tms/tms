require 'rails_helper'

RSpec.describe(Mutations::UpdateShipment) do
  subject(:result) { TMSSchema.execute(query, context: { authorizable: }, variables:).to_h }

  let(:authorizable) { create(:customer_user, companyable: broker_customer) }
  let(:broker_customer) { create(:broker_customer) }
  let(:query) do
    <<~GRAPHQL
      mutation($input: UpdateShipmentInput!) {
        updateShipment(input: $input) { shipment { loadId } }
      }
    GRAPHQL
  end
  let(:receiver_address) { create(:address, city: 'Fremont', region_iso31662: 'US-CA', street: nil, zip_code: '94536') }
  let(:shipment) { create(:shipment, broker_customer:, receiver_address:) }
  let(:variables) do
    {
      input: {
        bolNotes: 'Call ahead',
        customerReference: '1001',
        deliveryHoursEndAt: '2026-11-04T17:00:00-08:00',
        deliveryHoursStartAt: '2026-11-04T09:15:00-08:00',
        id: shipment.load_id.to_s,
        pickupHoursEndAt: '2026-11-03T16:30:00-08:00',
        pickupHoursStartAt: '2026-11-03T08:00:00-08:00',
        receiver: {
          address: { city: 'Fremont', regionIso31662: 'US_CA', street: '4011 Lana Tier', zipCode: '94536' },
          contactEmail: 'receiver@example.com',
          contactName: 'Rita Receiver',
          contactPhone: '5105550100',
          name: 'Receiver Co'
        },
        shipper: { contactName: 'Sam Shipper', name: 'Shipper Co' },
        shipperReference: '2002'
      }
    }
  end

  it { expect(result.dig('data', 'updateShipment', 'shipment')).to(eq('loadId' => shipment.load_id)) }

  context 'with the updated shipment' do
    before { result }

    it do
      expect(shipment.reload).to(
        have_attributes(
          bol_notes: 'Call ahead',
          customer_reference: '1001',
          delivery_hours_end_at: '5:00 PM',
          delivery_hours_start_at: '9:15 AM',
          pickup_hours_end_at: '4:30 PM',
          pickup_hours_start_at: '8:00 AM',
          receiver_address_name: 'Receiver Co',
          receiver_contact_email: 'receiver@example.com',
          receiver_contact_name: 'Rita Receiver',
          receiver_contact_phone: '+15105550100',
          shipper_address_name: 'Shipper Co',
          shipper_contact_name: 'Sam Shipper',
          shipper_reference: '2002',
          updated_by: authorizable
        )
      )
    end

    it do
      expect(shipment.reload.receiver_address).to(
        have_attributes(city: 'Fremont', id: receiver_address.id, street: '4011 Lana Tier', zip_code: '94536')
      )
    end
  end

  context 'when the attributes are invalid' do
    before do
      allow_any_instance_of(Shipment).to(receive(:save).and_return(false))
      result
    end

    it { expect(result['errors']).to(be_present) }
    it { expect(shipment.reload.bol_notes).not_to(eq('Call ahead')) }
  end

  context 'when the lane changes' do
    let(:variables) do
      input = super()[:input]

      { input: input.merge(receiver: input[:receiver].merge(address: input.dig(:receiver, :address).merge(zipCode: '94538'))) }
    end

    before { result }

    it { expect(result['errors'].first['extensions']).to(eq('code' => 'RATE_OUTDATED')) }
    it { expect(shipment.reload.receiver_address.zip_code).to(eq('94536')) }
  end

  context 'when the shipment does not exist' do
    let(:variables) { { input: { id: '0' } } }

    it { expect(result['errors'].first['extensions']).to(eq('code' => 'UNAUTHORIZED')) }
  end

  context 'when the user is a carrier on the shipment' do
    let(:authorizable) { create(:user, companyable: broker_carrier.carrier) }
    let(:broker_carrier) { create(:broker_carrier) }
    let(:shipment) { create(:shipment, broker_carrier:, broker_customer:, receiver_address:) }

    it { expect(result['errors'].first['extensions']).to(eq('code' => 'UNAUTHORIZED')) }
  end

  context 'when the user is a broker without access' do
    let(:authorizable) { create(:broker_user) }

    it { expect(result['errors'].first['extensions']).to(eq('code' => 'UNAUTHORIZED')) }
  end

  context 'when the user is another customer' do
    let(:authorizable) { create(:customer_user) }

    it { expect(result['errors'].first['extensions']).to(eq('code' => 'UNAUTHORIZED')) }
  end

  context 'when the user is a dispatcher' do
    let(:authorizable) { create(:broker_user) }

    before { authorizable.add_role(:dispatch) }

    it { expect(result.dig('data', 'updateShipment', 'shipment')).to(eq('loadId' => shipment.load_id)) }
  end
end
