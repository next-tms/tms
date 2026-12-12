require 'rails_helper'

RSpec.describe('layouts/_sidebar') do
  subject { rendered }

  before do
    create(:setting, key: 'name', value: 'Acme Freight')
    allow(view).to(receive_messages(allowed_to?: false, current_user:))
    render
  end

  context 'when a broker' do
    let(:current_user) { create(:root_broker_user) }

    it { is_expected.to(have_css("button.btn-close[aria-label='#{I18n.t('layouts.sidebar.close')}'][data-bs-dismiss='offcanvas']")) }
    it { is_expected.to(have_css('aside.col-lg-2 #sidebar.offcanvas-lg.offcanvas-start[data-controller="sidebar"]')) }
    it { is_expected.to(have_css('.offcanvas-title', text: 'Acme Freight')) }
    it { is_expected.to(have_link('Banks', class: 'nav-link', href: broker_banks_path)) }
    it { is_expected.to(have_link('Logout', class: 'nav-link', href: destroy_user_session_path)) }
  end

  context 'when a carrier' do
    let(:current_user) { create(:carrier_user) }

    it { is_expected.to(have_link('Accounts', class: 'nav-link', href: carrier_root_path)) }
    it { is_expected.to(have_link('Logout', class: 'nav-link', href: destroy_user_session_path)) }
    it { is_expected.not_to(have_link('Banks')) }
  end

  context 'when a customer' do
    let(:current_user) { create(:customer_user) }

    it { is_expected.to(have_link('Logout', class: 'nav-link', href: destroy_user_session_path)) }
    it { is_expected.to(have_link('Shipments', class: 'nav-link', href: customer_shipments_path)) }
    it { is_expected.not_to(have_link('Banks')) }
  end
end
