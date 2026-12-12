require 'rails_helper'

RSpec.describe('broker/shipments/_show_many') do
  subject { rendered }

  let(:locals) { { hide_search_form: true, q: nil, shipments: Shipment.where(id: shipment), td_names: ['status'] } }
  let(:shipment) { create(:shipment) }

  before { render(partial: 'broker/shipments/show_many', locals:) }

  it { is_expected.to(include(ShipmentsHelper::TABLE_DATA[:status][:display_name], 'Delivered')) }

  context 'with the broker_customer column' do
    let(:locals) { { hide_search_form: true, q: nil, shipments: Shipment.where(id: shipment), td_names: ['broker_customer'] } }

    it { is_expected.to(have_css('td.d-none.d-xxl-table-cell a', text: shipment.broker_customer.customer.name)) }
    it { is_expected.to(have_css('th.d-none.d-xxl-table-cell', text: ShipmentsHelper::TABLE_DATA[:broker_customer][:display_name])) }
  end

  context 'with the total_weight column' do
    let(:locals) { { hide_search_form: true, q: nil, shipments: Shipment.where(id: shipment), td_names: ['total_weight'] } }

    it { is_expected.to(have_css('th.d-none.d-xxl-table-cell', text: Shipment.human_attribute_name(:total_weight))) }
  end
end
