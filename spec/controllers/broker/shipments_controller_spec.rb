require 'rails_helper'

RSpec.describe(Broker::ShipmentsController) do
  let(:current_user) { create(:root_broker_user).tap { |user| user.add_role(:dispatch) } }
  let(:headers) { ExporterService.new(Shipment.none, authorizable: user).headers }
  let!(:setting) { create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles') }
  let(:shipment) { create(:shipment) }
  let(:user) { create(:root_broker_user) }

  before { sign_in(user) }

  %i[
    as_dispatcher
    booked
    delivered
    index
    missing_delivery_appointment
    missing_pricing
    missing_pro
    pending_delivery
    pending_departure
    pending_dispatch
    pending_found
    pending_pickup
    pending_quotation
  ].each do |action|
    describe "GET ##{action}" do
      context 'when CSV' do
        before { get(action, format: :csv) }

        it { is_expected.to(have_http_status(:ok)) }
        it { expect(response.media_type).to(eq('text/csv')) }
        it { expect(CSV.parse(response.body).first).to(eq(headers)) }
      end

      context 'when YAML' do
        before { get(action, format: :yaml) }

        it { is_expected.to(have_http_status(:ok)) }
        it { expect(response.media_type).to(eq('application/x-yaml')) }
      end

      context 'when HTML' do
        before { get(action) }

        it { is_expected.to(have_http_status(:ok)) }
      end
    end
  end

  describe 'export filters' do
    before do
      create(:shipment, broker_carrier: nil)
      create(:shipment, canceled_at: 1.hour.ago)
      create(:shipment).update!(dispatcher: user)
    end

    shared_examples 'report filter parity' do
      %i[
        as_dispatcher
        booked
        delivered
        missing_delivery_appointment
        missing_pricing
        missing_pro
        pending_delivery
        pending_departure
        pending_dispatch
        pending_found
        pending_pickup
        pending_quotation
      ].each do |action|
        it "lists the same shipments from a report as from ##{action}" do
          get(action)
          report = Report.new(filters: controller.__send__(:export_filters), record_type: 'Shipment')

          expect(report.records(user).map(&:id)).to(match_array(assigns(:shipments).map(&:id)))
        end
      end
    end

    it_behaves_like 'report filter parity'

    context 'when in accounts receivable with assigned customers' do
      let(:broker_customer) { create(:broker_customer) }
      let(:user) { create(:broker_user) }

      before do
        create(:broker_customer_sales_rep, broker_customer:, user:)
        create(:contact_role, contact: user.contact, role: :accounts_receivable)
        create(:shipment, broker_customer:)
      end

      it_behaves_like 'report filter parity'
    end
  end

  describe '#shipment_params' do
    subject { controller.__send__(:shipment_params).to_h }

    let(:attributes) do
      {
        items_attributes: { '0' => { quantity: '2', weight: '100' } },
        pickup_request_attributes: { reschedule_reason: 'weather' },
        receiver_address_attributes: { city: 'Portland' }
      }
    end

    before { controller.params = { shipment: attributes } }

    it { is_expected.to(eq(attributes.deep_stringify_keys)) }
  end

  describe 'GET #history' do
    let!(:item) { create(:item, shipment:) }
    let!(:older_setting) { create(:setting, key: 'name', updated_at: Time.utc(2025, 1, 1), value: 'Acme Freight') }
    let!(:setting) { create(:setting, key: 'time_zone_name', updated_at: Time.utc(2026, 1, 1, 0, 0, 0.1), value: 'America/Los_Angeles') }
    let(:user) { create(:root_broker_user).tap { |user| user.add_role(:dispatch) } }

    before { get(:history, params: { load_id: shipment.load_id }) }

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(assigns(:audits)).to(include(*shipment.audits)) }
    it { expect(assigns(:audits)).to(include(*item.audits)) }
    it { expect(assigns(:audits).map(&:created_at)).to(eq(assigns(:audits).map(&:created_at).sort.reverse)) }

    context 'when requested again with the ETag' do
      before { request.headers['If-None-Match'] = response.headers['ETag'] }

      context 'when nothing changed' do
        before { get(:history, params: { load_id: shipment.load_id }) }

        it { is_expected.to(have_http_status(:not_modified)) }
      end

      context 'when a Setting changed' do
        before do
          setting.update!(value: 'America/Denver', updated_at: 1.minute.from_now)
          get(:history, params: { load_id: shipment.load_id })
        end

        it { is_expected.to(have_http_status(:ok)) }
      end

      context 'when a Setting changed within the same second' do
        before do
          setting.update!(value: 'America/Denver', updated_at: Time.utc(2026, 1, 1, 0, 0, 0.2))
          get(:history, params: { load_id: shipment.load_id })
        end

        it { is_expected.to(have_http_status(:ok)) }
      end

      context 'when a Setting was destroyed' do
        before do
          older_setting.destroy!
          get(:history, params: { load_id: shipment.load_id })
        end

        it { is_expected.to(have_http_status(:ok)) }
      end

      context 'when current_user changed' do
        before do
          user.update!(time_zone_name: 'America/Denver', updated_at: 1.minute.from_now)
          sign_in(user)
          get(:history, params: { load_id: shipment.load_id })
        end

        it { is_expected.to(have_http_status(:ok)) }
      end
    end
  end

  %i[
    booked
    delivered
    missing_delivery_appointment
    pending_delivery
    pending_departure
    pending_dispatch
    pending_pickup
    pending_quotation
  ].each do |action|
    describe "GET ##{action}" do
      before { get(action) }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(unknown_includes(Shipment, assigns(:shipments).includes_values)).to(be_empty) }
    end
  end

  describe 'PATCH #upload_document' do
    let(:document) { fixture_file_upload('pod.pdf', 'application/pdf') }

    before { patch(:upload_document, params: { load_id: shipment.load_id, shipment: { document:, document_type: 'carrier_pod' } }) }

    it { is_expected.to(redirect_to(documents_broker_shipment_path(shipment))) }
    it { expect(shipment.reload.carrier_pod).to(be_attached) }

    context 'without a document' do
      let(:document) { nil }

      it { is_expected.to(redirect_to(documents_broker_shipment_path(shipment))) }
      it { expect(flash[:error]).to(be_present) }
      it { expect(shipment.reload.carrier_pod).not_to(be_attached) }
    end
  end

  describe 'GET #show' do
    before { get(:show, params: { load_id: shipment.load_id }) }

    it { is_expected.to(have_http_status(:ok)) }

    context 'without access to the shipment' do
      let(:user) { create(:broker_user) }

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end

  describe 'GET #index with a search' do
    before do
      create(:shipment)
      get(:index, format: :csv, params: { q: { Shipment::SEARCH_PREDICATE => shipment.shipper_name } })
    end

    it { expect(CSV.parse(response.body, headers: true).pluck(Shipment.human_attribute_name(:load_id))).to(eq([shipment.load_id.to_s])) }
  end
end
