require 'rails_helper'

RSpec.describe(ExportColumns) do
  subject(:export_columns) { described_class.new(record_class, authorizable) }

  let(:authorizable) { create(:broker_user) }
  let(:customer_user) { create(:customer_user) }
  let(:record_class) { Shipment }

  describe '.customer' do
    subject(:customer_columns) { described_class.customer(Shipment) }

    it { expect(customer_columns.authorizable).to(be_customer) }
    it { expect(customer_columns.record_class).to(eq(Shipment)) }
  end

  describe '.path' do
    it { expect(described_class.path(nil)).to(eq([])) }
    it { expect(described_class.path('broker_customer.office_address')).to(eq(['broker_customer', 'office_address'])) }
  end

  describe '.split' do
    it { expect(described_class.split('load_id')).to(eq([nil, 'load_id'])) }
    it { expect(described_class.split('shipper_address.zip_code')).to(eq(['shipper_address', 'zip_code'])) }
    it { expect(described_class.split('broker_customer.office_address.city')).to(eq(['broker_customer.office_address', 'city'])) }
    it { expect(described_class.split(:load_id)).to(eq([nil, 'load_id'])) }
  end

  describe '#association?' do
    it { is_expected.to(be_association(nil)) }
    it { is_expected.to(be_association('broker_customer.office_address')) }
    it { is_expected.not_to(be_association('broker')) }
    it { expect(described_class.new(Shipment, customer_user)).not_to(be_association('broker_carrier')) }
    it { expect(described_class.new(Contact, authorizable)).not_to(be_association('contact_roles')) }
    it { expect(described_class.new(Receivable, authorizable)).to(be_association('shipment.broker_carrier.broker_customer')) }

    it do
      expect(described_class.new(Receivable, authorizable)).not_to(be_association('shipment.broker_carrier.broker_customer.office_address'))
    end
  end

  describe '#associations' do
    it { expect(export_columns.associations).to(include('broker_carrier', 'broker_customer', 'shipper_address')) }

    it do
      expect(export_columns.associations('broker_customer')).to(eq(['broker_customer.office_address',
                                                                    'broker_customer.primary_pickup_address']))
    end

    it { expect(described_class.new(Receivable, authorizable).associations('shipment.broker_carrier.broker_customer')).to(eq([])) }

    it do
      expect(described_class.new(Shipment, customer_user).associations).to(eq(['broker_customer', 'receiver_address', 'shipper_address']))
    end
  end

  describe '#at' do
    it { expect(export_columns.at).to(include('load_id', 'total_cost')) }
    it { expect(export_columns.at('broker_customer.office_address')).to(include('broker_customer.office_address.city')) }
    it { expect(described_class.new(Shipment, customer_user).at).not_to(include('broker_notes', 'carrier_cost', 'total_cost')) }
  end

  describe '#column?' do
    it { is_expected.to(be_column('load_id')) }
    it { is_expected.to(be_column('broker_customer.office_address.city')) }
    it { is_expected.not_to(be_column('broker_customer.office_address.destroy')) }
    it { expect(described_class.new(Shipment, customer_user)).not_to(be_column('broker_carrier.broker_customer.name')) }
    it { expect(described_class.new(Shipment, customer_user)).not_to(be_column('total_cost')) }
  end

  describe '#customer?' do
    it { is_expected.to(be_customer('load_id')) }
    it { is_expected.to(be_customer('broker_customer.office_address.city')) }
    it { is_expected.not_to(be_customer('total_cost')) }
  end

  describe '#default' do
    subject { export_columns.default }

    it { is_expected.to(include('load_id', 'shipper_address.zip_code')) }
    it { is_expected.not_to(include(*ShipmentPolicy::CUSTOMER_METHODS.map(&:to_s))) }
  end

  describe '#header' do
    it { expect(export_columns.header('customer_reference')).to(eq('PO #')) }
    it { expect(export_columns.header('shipper_address.zip_code')).to(eq("#{Address.human_attribute_name(:zip_code)} (Shipper address)")) }
    it { expect(export_columns.header('broker_customer.office_address.city')).to(eq('City (Broker customer › Office address)')) }
  end

  describe '#label' do
    it { expect(export_columns.label('total_cost')).to(eq(Shipment.human_attribute_name(:total_cost))) }
    it { expect(export_columns.label('broker_customer.office_address.city')).to(eq('City')) }
  end

  describe '#model' do
    it { expect(export_columns.model).to(eq(Shipment)) }
    it { expect(export_columns.model('broker_customer.office_address')).to(eq(Address)) }
  end

  describe '#preloads' do
    it { expect(export_columns.preloads(['load_id'])).to(eq([])) }
    it { expect(export_columns.preloads(['carrier_name'])).to(eq([:tracking_carrier, { broker_carrier: :carrier }])) }
    it { expect(export_columns.preloads(['broker_customer.name'])).to(eq([{ broker_customer: [:customer] }])) }
  end
end
