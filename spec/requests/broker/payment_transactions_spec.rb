require 'rails_helper'

RSpec.describe('Broker::PaymentTransactions') do
  before do
    seed_settings
    sign_in(create(:root_broker_user))
  end

  describe 'GET /broker/bills/due' do
    before { get('/broker/bills/due') }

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

  describe 'PATCH /broker/bills/:id' do
    before { patch("/broker/bills/#{create(:payment_transaction).id}", params: { payment_transaction: { shipment_load_id: 0 } }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }
  end

  describe 'POST /broker/bills' do
    let(:broker_carrier) { create(:broker_carrier) }
    let(:payment_transaction) { { broker_carrier_id: broker_carrier.id } }

    before { post('/broker/bills', params: { payment_transaction: }) }

    it { is_expected.to(have_http_status(:unprocessable_content)) }

    context 'with a statement that has no new bills' do
      let(:csv) { Rack::Test::UploadedFile.new(StringIO.new("balance,date,pro\n"), 'text/csv', original_filename: 'statement.csv') }
      let(:payment_transaction) { { broker_carrier_id: broker_carrier.id, csv: } }

      it { is_expected.to(have_http_status(:unprocessable_content)) }
    end
  end
end
