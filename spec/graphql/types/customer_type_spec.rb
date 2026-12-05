require 'rails_helper'

RSpec.describe(Types::CustomerType) do
  subject(:data) { result.dig('data', 'customer') }

  let(:authorizable) { create(:broker_user).tap { |broker_user| broker_user.add_role(:dispatch) } }
  let(:broker_carrier) { create(:broker_carrier, broker_customer:) }
  let(:broker_customer) { create(:broker_customer, customer: create(:customer, legal_name: 'Acme Holdings Inc', name: 'Acme')) }
  let(:errors) { result['errors'].pluck('message') }

  let(:query) do
    <<~GRAPHQL
      query($id: ID!) {
        customer(id: $id) {
          carrierAccounts { items { id } }
          legalName
          name
          officeAddress { id }
          primaryPickupAddress { id }
          shipments(filter: { shipperNameEq: "Acme" }) { items { id } }
        }
      }
    GRAPHQL
  end

  let(:result) { TMSSchema.execute(query, context: { authorizable: }, variables: { id: broker_customer.id }).to_h }

  let!(:shipment) { create(:shipment, broker_carrier:, broker_customer:, shipper_address: create(:address, name: 'Acme')) }

  before { create(:shipment, broker_carrier:, shipper_address: create(:address, name: 'Acme')) }

  it { expect(data['carrierAccounts']).to(eq('items' => [{ 'id' => broker_carrier.id.to_s }])) }
  it { expect(data['legalName']).to(eq('Acme Holdings Inc')) }
  it { expect(data['name']).to(eq('Acme')) }
  it { expect(data['officeAddress']).to(eq('id' => broker_customer.office_address_id.to_s)) }
  it { expect(data['primaryPickupAddress']).to(eq('id' => broker_customer.primary_pickup_address_id.to_s)) }
  it { expect(data['shipments']).to(eq('items' => [{ 'id' => shipment.load_id.to_s }])) }

  describe '.policy_class' do
    it { expect(described_class.policy_class).to(eq(BrokerCustomerPolicy)) }
  end

  describe '#invoices' do
    let(:authorizable) { create(:broker_user).tap { |broker_user| broker_user.add_role(:root) } }
    let(:query) { "query($id: ID!) { customer(id: $id) { invoices(filter: { shipmentIdEq: #{shipment.id} }) { items { id } } } }" }
    let!(:receivable) { create(:receivable, shipment:) }

    let(:broker_customer) do
      create(:broker_customer, requires_carrier_bol_on_receivables: false, requires_carrier_pod_on_receivables: false)
    end

    before do
      create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles')
      create(:receivable, shipment: create(:shipment, broker_carrier:, broker_customer:))
      create(:receivable)
    end

    it { expect(data['invoices']).to(eq('items' => [{ 'id' => receivable.id.to_s }])) }
  end

  describe 'markup fields' do
    let(:query) { 'query($id: ID!) { customer(id: $id) { defaultUpchargeCents defaultUpchargeCurrency defaultUpchargePercentage } }' }

    before { broker_customer.update!(default_upcharge_cents: 500, default_upcharge_percentage: 10) }

    it { expect(data.values).to(all(be_present)) }

    context 'when the user is a customer' do
      let(:authorizable) { create(:customer_user, companyable: broker_customer) }

      it { expect(errors).to(include("Field 'defaultUpchargeCents' doesn't exist on type 'Customer'")) }
    end
  end

  describe 'note fields' do
    let(:query) { 'query($id: ID!) { customer(id: $id) { internalNotes } }' }

    before { broker_customer.update!(internal_notes: 'Credit hold') }

    it { expect(data).to(eq('internalNotes' => 'Credit hold')) }

    context 'when the user is a customer' do
      let(:authorizable) { create(:customer_user, companyable: broker_customer) }

      it { expect(errors).to(include("Field 'internalNotes' doesn't exist on type 'Customer'")) }
    end
  end
end
