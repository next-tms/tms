require 'rails_helper'

RSpec.describe(ApplicationHelper) do
  describe '#address_controller_data' do
    subject { helper.address_controller_data }

    it { is_expected.to(eq(address_region_mismatch_value: I18n.t('addresses.region_mismatch'), controller: 'address')) }
  end

  describe '#clean_sentence' do
    subject { helper.clean_sentence('shipper_zip: Unknown zip code') }

    it { is_expected.to(eq('Unknown ZIP Code')) }
  end

  describe '#copyright' do
    subject { helper.copyright }

    before { stub_const('ApplicationHelper::COPYRIGHT', 'Copyright © 2021-2026 Example LLC') }

    it { is_expected.to(eq('Copyright © 2021-2026 Example LLC')) }
  end

  describe '#homepage' do
    subject { helper.homepage }

    it { is_expected.to(eq(root_path)) }

    context 'when website_homepage is set' do
      before { create(:setting, key: 'website_homepage', value: 'https://example.com') }

      it { is_expected.to(eq('https://example.com')) }
    end
  end

  describe '#trademarks' do
    subject { helper.trademarks }

    it { is_expected.to(eq(zip_code: { symbol: '™', term: 'ZIP Code' })) }
  end
end
