require 'rails_helper'

RSpec.describe(ExportsHelper) do
  describe '#export_column_label' do
    let(:export_columns) { ExportColumns.new(Shipment, create(:broker_user)) }

    it { expect(helper.export_column_label(export_columns, 'total_cost')).to(eq(Shipment.human_attribute_name(:total_cost))) }
    it { expect(helper.export_column_label(export_columns, 'broker_customer.office_address.city')).to(eq('City')) }

    it do
      expect(helper.export_column_label(export_columns, 'load_id', mark_internal: true)).to(eq(Shipment.human_attribute_name(:load_id)))
    end

    it { expect(helper.export_column_label(export_columns, 'total_cost', mark_internal: true)).to(include('Internal')) }
  end

  describe '#export_columns_frame_id' do
    subject { helper.export_columns_frame_id(Shipment, 'broker_customer.office_address') }

    it { is_expected.to(eq('export-columns-shipment-broker_customer-office_address')) }
  end

  describe '#query_hidden_fields' do
    subject(:fields) { helper.query_hidden_fields(query, namespace) }

    let(:namespace) { nil }
    let(:query) { { 'active' => true, 'status_in' => ['booked', 'delivered'] } }

    it { is_expected.to(include('<input type="hidden" name="active" value="true"')) }
    it { is_expected.to(include('name="status_in[]" value="booked"', 'name="status_in[]" value="delivered"')) }

    context 'with a namespace' do
      let(:namespace) { 'report[filters]' }

      it { is_expected.to(include('name="report[filters][active]" value="true"', 'name="report[filters][status_in][]" value="booked"')) }
    end
  end
end
