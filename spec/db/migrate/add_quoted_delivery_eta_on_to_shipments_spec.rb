require 'rails_helper'
require Rails.root.join('db/migrate/20261212173610_add_quoted_delivery_eta_on_to_shipments')

RSpec.describe(AddQuotedDeliveryEtaOnToShipments) do
  let(:connection) { ActiveRecord::Base.connection }
  let(:migration) { described_class.new }
  let(:shipment) { create(:shipment, picked_up_at: nil, shipper_address: build(:address, time_zone_name: 'America/Los_Angeles')) }
  let(:shipment_table) { Class.new(ApplicationRecord) { self.table_name = 'shipments' } }
  let(:unpriced_shipment) { create(:shipment) }

  before do
    create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles')
    shipment.update!(applied_rate: create(:rate, shipment:, transit_days: 3))
    shipment.update!(picked_up_at: Time.zone.local(2026, 12, 9, 20), updated_at: 1.day.ago)
    unpriced_shipment
    ActiveRecord::Migration.suppress_messages { migration.down }
  end

  after { Shipment.reset_column_information }

  describe '#down' do
    it { expect(connection.column_exists?(:shipments, :quoted_delivery_eta_on)).to(be(false)) }
  end

  describe '#up' do
    before { ActiveRecord::Migration.suppress_messages { migration.up } }

    it { expect(shipment_table.find(shipment.id).quoted_delivery_eta_on).to(eq(Date.new(2026, 12, 14))) }
    it { expect(shipment_table.find(shipment.id).updated_at).to(be < 1.hour.ago) }
    it { expect(shipment_table.find(unpriced_shipment.id).quoted_delivery_eta_on).to(be_nil) }
  end
end
