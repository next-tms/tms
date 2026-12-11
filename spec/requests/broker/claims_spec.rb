require 'rails_helper'

RSpec.describe('Broker::Claims') do
  subject { response }

  let(:claim) { Claim.create!(due_on: Date.current, shipment:) }
  let(:claim_items_attributes) { { '0' => { total: '50' } } }
  let(:shipment) { create(:shipment) }

  before do
    seed_settings
    sign_in(create(:root_broker_user).tap { |user| user.add_role(:claims) })
  end

  describe 'PATCH /broker/claims/:id' do
    before { patch("/broker/claims/#{claim.id}", params: { claim: { claim_items_attributes: } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end

  describe 'POST /broker/claims' do
    before { post('/broker/claims', params: { claim: { claim_items_attributes:, due_on: Date.current, shipment_id: shipment.id } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end
end
