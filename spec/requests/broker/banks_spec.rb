require 'rails_helper'

RSpec.describe('Broker::Banks') do
  subject { response }

  let(:bank) { create(:bank) }

  before do
    seed_settings
    sign_in(create(:root_broker_user).tap { |user| user.add_role(:accounts_payable) })
  end

  describe 'PATCH /broker/bank-accounts/:id' do
    before { patch("/broker/bank-accounts/#{bank.id}", params: { bank: { name: '' } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end

  describe 'POST /broker/bank-accounts' do
    before { post('/broker/bank-accounts', params: { bank: { name: '' } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end
end
