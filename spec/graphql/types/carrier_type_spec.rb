require 'rails_helper'

RSpec.describe(Types::CarrierType) do
  subject(:data) { TMSSchema.execute(query, context:, variables: { id: carrier.id }).to_h.dig('data', 'carrier') }

  let!(:broker_carrier) { create(:broker_carrier, carrier:) }
  let(:carrier) { create(:carrier, legal_name: 'Acme Freight LLC', name: 'Acme') }
  let(:context) { { authorizable: create(:broker_user) } }
  let(:query) { 'query($id: ID!) { carrier(id: $id) { accounts { items { id } } legalName name } }' }

  before { create(:broker_carrier) }

  it { expect(data['accounts']).to(eq('items' => [{ 'id' => broker_carrier.id.to_s }])) }
  it { expect(data['legalName']).to(eq('Acme Freight LLC')) }
  it { expect(data['name']).to(eq('Acme')) }

  describe '#bills' do
    let(:context) { { authorizable: create(:broker_user).tap { |broker_user| broker_user.add_role(:root) } } }
    let!(:payment_transaction) { create(:payment_transaction, broker_carrier:, invoice: 'INV-1') }
    let(:query) { 'query($id: ID!) { carrier(id: $id) { bills(filter: { invoiceEq: "INV-1" }) { items { id } } } }' }

    before do
      create(:payment_transaction, broker_carrier:, invoice: 'INV-2')
      create(:payment_transaction, invoice: 'INV-1')
    end

    it { expect(data['bills']).to(eq('items' => [{ 'id' => payment_transaction.id.to_s }])) }
  end

  describe '#shipments' do
    let(:context) { { authorizable: create(:broker_user).tap { |broker_user| broker_user.add_role(:dispatch) } } }
    let(:query) { 'query($id: ID!) { carrier(id: $id) { shipments(filter: { shipperNameEq: "Acme" }) { items { id } } } }' }
    let!(:shipment) { create(:shipment, broker_carrier:, shipper_address: create(:address, name: 'Acme')) }

    before do
      create(:shipment, broker_carrier:, shipper_address: create(:address, name: 'Other'))
      create(:shipment, shipper_address: create(:address, name: 'Acme'))
    end

    it { expect(data['shipments']).to(eq('items' => [{ 'id' => shipment.load_id.to_s }])) }
  end
end
