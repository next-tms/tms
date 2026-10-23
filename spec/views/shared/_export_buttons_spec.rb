require 'rails_helper'

RSpec.describe('shared/_export_buttons') do
  subject { rendered }

  let(:allowed) { true }
  let(:export_record_class) { Receivable }
  let(:user) { create(:broker_user) }

  before do
    controller.request.path_parameters.merge!(action: 'index', controller: 'broker/receivables')
    controller.request.query_parameters.merge!(columns: ['due_by'], page: '2', q: { shipment_load_id_text_i_cont: 'Jimmy' })

    without_partial_double_verification do
      allow(view).to(
        receive_messages(
          allowed_to?: allowed,
          current_user: user,
          export_record_class:,
          export_filters: { 'active' => true, 'dispatched_by' => 7 },
          exportable?: export_record_class.present?
        )
      )
    end

    render(partial: 'shared/export_buttons')
  end

  it { is_expected.to(include('class="btn btn-secondary me-auto" formaction="/broker/reports/new">Create Report')) }
  it { is_expected.not_to(include('btn-outline')) }
  it { is_expected.to(match(/type="hidden" name="columns\[\]" value=""/)) }
  it { is_expected.to(include('name="record_type" value="Receivable"')) }
  it { is_expected.to(include('name="filters[active]" value="true"', 'name="filters[dispatched_by]" value="7"')) }

  context 'when not allowed to create reports' do
    let(:allowed) { false }

    it { is_expected.not_to(include('Create Report', 'name="record_type"')) }
    it { is_expected.to(include('Export CSV')) }
  end

  it do
    is_expected.to(include('data-bs-target="#export-modal-receivable"', 'id="export-modal-receivable"',
                           'id="export-modal-receivable-title"'))
  end

  it { is_expected.to(include('Export CSV', 'Export YAML')) }
  it { is_expected.to(include('action="/broker/receivables.csv"', 'formaction="/broker/receivables.yaml"')) }
  it { is_expected.to(include('name="q[shipment_load_id_text_i_cont]" value="Jimmy"')) }
  it { is_expected.not_to(include('name="page"')) }

  it 'lists every available column' do
    ExporterService.available_columns(Receivable, user).each { |column| expect(rendered).to(include("value=\"#{column}\"")) }
  end

  it 'checks the default columns' do
    ExporterService.default_columns(Receivable, user).each do |column|
      expect(rendered).to(match(/value="#{Regexp.escape(column)}"[^>]* checked="checked"/))
    end
  end

  context 'when not exportable' do
    let(:export_record_class) { nil }

    it { is_expected.not_to(include('Export CSV', 'Export YAML', 'export-modal')) }
  end
end
