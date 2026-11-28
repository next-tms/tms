require 'rails_helper'

RSpec.describe('Application layout') do
  let(:current_user) { create(:root_broker_user) }

  before do
    seed_settings
    sign_in(current_user)
    get(broker_shipments_path)
  end

  it { is_expected.to(have_http_status(:ok)) }
  it { expect(response.body).to(include('<meta name="turbo-prefetch" content="false"/>')) }
  it { expect(response.body).to(include(due_broker_payment_transactions_path)) }

  context 'when the user gains a role' do
    let(:current_user) { create(:broker_user).tap { |broker_user| broker_user.add_role(:dispatch) } }

    before do
      current_user.add_role(:accounts_payable)
      get(broker_shipments_path, headers: { 'If-None-Match' => response.headers['ETag'] })
    end

    it { is_expected.to(have_http_status(:ok)) }
  end

  context 'when Wave Accounting is connected' do
    before do
      create(:integration, :wave)
      get(broker_shipments_path, headers: { 'If-None-Match' => response.headers['ETag'] })
    end

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).not_to(include(due_broker_payment_transactions_path)) }
  end
end
