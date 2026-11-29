require 'rails_helper'

RSpec.describe('layouts/_nav') do
  subject { rendered }

  before do
    create(:setting, key: 'name', value: 'Acme Freight')
    create(:setting, key: 'website_homepage', value: 'https://example.com')
  end

  context 'when signed in' do
    let(:current_user) { create(:root_broker_user) }

    before do
      allow(view).to(receive_messages(current_user:, user_signed_in?: true))
      render
    end

    it { is_expected.to(have_css("button[aria-label='#{I18n.t('layouts.nav.toggle_sidebar')}'][data-bs-target='#sidebar']")) }
    it { is_expected.to(have_link('Acme Freight', href: root_path)) }
  end

  context 'when signed out' do
    before do
      allow(view).to(receive(:user_signed_in?).and_return(false))
      render
    end

    it { is_expected.to(have_link('Acme Freight', href: 'https://example.com')) }
    it { is_expected.not_to(have_css("button[data-bs-toggle='offcanvas']")) }
  end
end
