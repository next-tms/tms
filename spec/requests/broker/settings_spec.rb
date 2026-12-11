require 'rails_helper'

RSpec.describe('Broker::Settings') do
  subject { response }

  let(:setting) { create(:setting) }

  before do
    seed_settings
    sign_in(create(:root_broker_user).tap { |user| user.add_role(:accounts_payable) })
  end

  describe 'PATCH /broker/settings/:id' do
    before { patch("/broker/settings/#{setting.id}", params: { setting: { key: 'name' } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end

  describe 'POST /broker/settings' do
    before { post('/broker/settings', params: { setting: { key: 'name', value: 'Acme' } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end
end
