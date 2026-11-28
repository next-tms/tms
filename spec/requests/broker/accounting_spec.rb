require 'rails_helper'

RSpec.describe('Broker::Accounting') do
  let(:quickbooks) { I18n.t('activerecord.enums.integration.kinds.quickbooks') }
  let(:text) { Nokogiri::HTML(response.body).at_css('body').text.squish }
  let(:wave) { I18n.t('activerecord.enums.integration.kinds.wave') }

  before do
    seed_settings
    sign_in(create(:root_broker_user))
    get('/broker/settings/company/accounting')
  end

  describe 'GET /broker/settings/company/accounting' do
    it { expect(text).to(include(I18n.t('broker.accounting.show.connect', name: quickbooks))) }
    it { expect(text).to(include(I18n.t('broker.accounting.show.connect', name: wave))) }
    it { expect(text).to(include(I18n.t('broker.accounting.show.disconnected'))) }

    context 'when Wave Accounting is connected' do
      before do
        create(:integration, :wave)
        get('/broker/settings/company/accounting')
      end

      it { expect(text).to(include(I18n.t('broker.accounting.show.connected', name: wave))) }
    end
  end
end
