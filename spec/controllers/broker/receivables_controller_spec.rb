require 'rails_helper'

RSpec.describe(Broker::ReceivablesController) do
  let(:user) { create(:root_broker_user) }

  before { sign_in(user) }

  describe 'GET #index' do
    context 'when CSV' do
      before { get(:index, format: :csv) }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(response.media_type).to(eq('text/csv')) }
      it { expect(CSV.parse(response.body).first).to(eq(ExporterService.new(Receivable.none, authorizable: user).headers)) }
    end

    context 'when YAML' do
      before { get(:index, format: :yaml) }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(response.media_type).to(eq('application/x-yaml')) }
    end

    context 'when sorted by total' do
      let!(:receivables) do
        [200, 100].map do |total_cents|
          create(:receivable, shipment: create(:shipment, broker_customer: create(:broker_customer, :without_receivable_documents)),
                              total_cents:)
        end
      end

      before { get(:index, params: { q: { s: 'total_cents asc' } }) }

      it { expect(assigns(:receivables)).to(eq(receivables.reverse)) }
    end
  end

  describe '#receivable_params' do
    subject { controller.__send__(:receivable_params).to_h }

    let(:attributes) { { invoiced: '1' } }

    before { controller.params = { receivable: attributes } }

    it { is_expected.to(eq(attributes.deep_stringify_keys)) }
  end
end
