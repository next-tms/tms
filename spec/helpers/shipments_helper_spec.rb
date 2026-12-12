require 'rails_helper'

RSpec.describe(ShipmentsHelper) do
  describe '#accessorial_options' do
    subject(:options) { helper.accessorial_options(nil) }

    let!(:accessorial) { create(:accessorial, name: 'Lift gate', transponder_code: 'liftgate_delivery') }

    it { is_expected.to(include(['Lift gate', accessorial.id.to_s], ['Residential Delivery', 'residential_delivery'])) }
    it { expect(options.map(&:last)).not_to(include('liftgate_delivery')) }

    context 'when called again' do
      before do
        options
        allow(Accessorial).to(receive(:eligible))
      end

      it { expect(helper.accessorial_options(nil)).to(eq(options)) }
    end
  end

  describe '#charges_confirmed_note' do
    subject(:note) { helper.charges_confirmed_note(shipment) }

    let(:shipment) { create(:shipment, charges_confirmed: false) }
    let(:user) { create(:broker_user, first_name: '<b>Jane</b>', last_name: 'Doe') }

    before do
      allow(helper).to(receive(:current_user))
      create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles')

      Timecop.freeze(Time.utc(2026, 7, 14, 17)) { Audited.audit_class.as_user(user) { shipment.update!(charges_confirmed: true) } }
    end

    it { is_expected.to(start_with('Shipment Charges Confirmed by &lt;b&gt;Jane&lt;/b&gt; Doe at <time ')) }
    it { is_expected.to(include('datetime="2026-07-14T10:00:00-07:00" data-controller="time"')) }
  end

  describe '#shipment_table_data' do
    subject { helper.shipment_table_data(['pro', 'promised_delivery_by', 'shipper'], shipments) }

    let(:shipments) { Shipment.all }

    before { create(:shipment, pro: '123', promised_delivery_by: nil) }

    it { is_expected.to(include(ShipmentsHelper::TABLE_DATA[:pro], ShipmentsHelper::TABLE_DATA[:shipper])) }
    it { is_expected.not_to(include(ShipmentsHelper::TABLE_DATA[:promised_delivery_by])) }

    context 'when only a shipment on another page has the column' do
      let(:shipments) { Shipment.order(:id).limit(1) }

      before { create(:shipment, promised_delivery_by: Time.current) }

      it { is_expected.to(include(ShipmentsHelper::TABLE_DATA[:promised_delivery_by])) }
    end
  end

  describe '#table_data_columns' do
    subject { helper.table_data_columns(table_data).map(&:name) }

    let(:table_data) { ShipmentsHelper::TABLE_DATA[:delivery_appointment_at] }

    it { is_expected.to(eq(['delivery_appointment_at', 'delivery_appointment_on'])) }

    context 'when the column is not a shipments column' do
      let(:table_data) { ShipmentsHelper::TABLE_DATA[:broker_customer] }

      it { is_expected.to(be_empty) }
    end
  end

  describe '#table_data_display_name' do
    subject { helper.table_data_display_name(table_data) }

    let(:table_data) { ShipmentsHelper::TABLE_DATA[:pro] }

    it { is_expected.to(eq(Shipment.human_attribute_name(:pro))) }

    context 'when the column has a display name' do
      let(:table_data) { ShipmentsHelper::TABLE_DATA[:status] }

      it { is_expected.to(eq(table_data[:display_name])) }
    end
  end

  describe '#table_data_filled' do
    subject { helper.table_data_filled(table_data).to_sql }

    let(:table_data) { ShipmentsHelper::TABLE_DATA[:pro] }

    it { is_expected.to(eq(%q{BOOL_OR("shipments"."pro" IS NOT NULL AND "shipments"."pro" != '')})) }

    context 'when the column is not a string' do
      let(:table_data) { ShipmentsHelper::TABLE_DATA[:promised_delivery_by] }

      it { is_expected.to(eq('BOOL_OR("shipments"."promised_delivery_by" IS NOT NULL)')) }
    end
  end

  describe '#website_homepage_host' do
    subject { helper.website_homepage_host }

    it { is_expected.to(be_nil) }

    context 'when website_homepage is set' do
      before { create(:setting, key: 'website_homepage', value: 'https://example.com/about') }

      it { is_expected.to(eq('example.com')) }
    end
  end
end
