require 'rails_helper'

RSpec.describe('broker/shipments/_show_many_td_total_weight') do
  subject { rendered }

  let(:shipment) { create(:shipment, items: build_list(:item, 2, weight: 1005)) }

  before { render(partial: 'broker/shipments/show_many_td_total_weight', locals: { shipment: }) }

  it { is_expected.to(have_css('td.d-none.d-xxl-table-cell', exact_text: '2,010 lbs')) }
end
