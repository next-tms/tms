require 'rails_helper'

RSpec.describe('broker/reports/show') do
  subject { rendered }

  let(:from) { Date.new(2026, 10, 1) }
  let(:report) { Report::Preset.find('freight-report') }
  let(:shipments) { [] }
  let(:to) { Date.new(2026, 10, 31) }
  let(:user) { create(:root_broker_user) }

  before do
    create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles')
    shipments
    assign(:from, from)
    assign(:preview, report.exporter(user, from:, to:))
    assign(:report, report)
    assign(:to, to)
    assign(:today, Date.new(2026, 10, 22))
    allow(controller).to(receive(:authorization_context).and_return({ authorizable: user }))
    render
  end

  it { is_expected.to(include('Freight Report', report.description, 'Download CSV', 'Download YAML', 'Duplicate')) }
  it { is_expected.to(include("No #{Shipment.model_name.human(count: :other).downcase} match")) }
  it { is_expected.to(include('href="/broker/reports/new?duplicate=freight-report"', 'class="nav-link reports-show"')) }
  it { is_expected.not_to(include('reports-edit', 'btn-outline')) }
  it { is_expected.to(include('value="2026-10-01"', 'value="2026-10-31"')) }
  it { expect(rendered.scan('data-flatpickr-max-date="2026-10-22"').size).to(eq(2)) }
  it { is_expected.not_to(include('internal columns')) }

  context 'with shipments' do
    let(:shipments) { [create(:shipment, created_at: Time.utc(2026, 10, 15))] }

    it { is_expected.to(include(*report.headers.values, shipments.first.load_id.to_s)) }
  end

  context 'with internal columns' do
    let(:report) { create(:report, columns: ['load_id', 'total_cost']) }

    it do
      is_expected.to(include('internal columns', Shipment.human_attribute_name(:total_cost), "href=\"/broker/reports/#{report.id}/edit\"",
                             "duplicate=#{report.id}"))
    end
  end

  context 'without a date attribute' do
    let(:report) { create(:report, record_type: 'Contact', columns: ['first_name']) }

    it { is_expected.not_to(include('name="from"', 'name="to"', 'value="Preview"')) }
    it { is_expected.to(include(Contact.human_attribute_name(:first_name), user.contact.first_name)) }
  end
end
