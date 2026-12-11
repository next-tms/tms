require 'rails_helper'

RSpec.describe('Broker::Payments') do
  before { sign_in(create(:root_broker_user)) }

  describe 'GET /broker/payments/due' do
    before do
      seed_settings
      get('/broker/payments/due')
    end

    it { is_expected.to(have_http_status(:ok)) }

    context 'with a matching ETag' do
      before { get('/broker/payments/due', headers: { 'If-None-Match' => response.headers['ETag'] }) }

      it { is_expected.to(have_http_status(:not_modified)) }
    end

    context 'when Wave Accounting is connected' do
      before do
        create(:integration, :wave)
        get('/broker/payments/due')
      end

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end

  describe 'PATCH /broker/payments/:id' do
    let(:payment) { create(:payment) }

    before do
      seed_settings
      patch("/broker/payments/#{payment.id}", params: { payment: { due_on: '' } })
    end

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end

  describe 'POST /broker/payments' do
    before do
      seed_settings
      post('/broker/payments', params: { broker_carrier_id: create(:broker_carrier).id, cutoff_date: '' })
    end

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end

  describe 'POST /broker/payment/due_payment_transactions' do
    let(:broker_carrier) { create(:broker_carrier) }

    before do
      create(:payment_transaction, broker_carrier:, due_on: Date.new(2026, 10, 1))
      create(:payment_transaction, broker_carrier:, due_on: Date.new(2026, 12, 1))
      post('/broker/payment/due_payment_transactions', params: { broker_carrier_id: broker_carrier.id, cutoff_date: '2026-11-01' })
    end

    it do
      expect(response.parsed_body).to(
        eq(
          'broker_carrier_name' => broker_carrier.broker_customer_specific_name,
          'date' => 'Nov  1 2026',
          'payment_transactions_count' => 1
        )
      )
    end
  end
end
