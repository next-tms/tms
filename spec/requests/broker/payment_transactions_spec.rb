require 'rails_helper'

RSpec.describe('Broker::PaymentTransactions') do
  before do
    seed_settings
    sign_in(create(:root_broker_user))
    get('/broker/bills/due')
  end

  describe 'GET /broker/bills/due' do
    it { is_expected.to(have_http_status(:ok)) }

    context 'with a matching ETag' do
      before { get('/broker/bills/due', headers: { 'If-None-Match' => response.headers['ETag'] }) }

      it { is_expected.to(have_http_status(:not_modified)) }
    end

    context 'when Wave Accounting is connected' do
      before do
        create(:integration, :wave)
        get('/broker/bills/due')
      end

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end
end
