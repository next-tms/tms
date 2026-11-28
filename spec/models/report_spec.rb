require 'rails_helper'

RSpec.describe(Report) do
  subject(:report) { build(:report) }

  before { create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles') }

  describe 'relationships' do
    it { is_expected.to(belong_to(:created_by).class_name('User')) }
  end

  describe 'validations' do
    it { is_expected.to(be_valid) }
    it { is_expected.to(validate_presence_of(:columns)) }
    it { is_expected.to(validate_presence_of(:name)) }
    it { is_expected.to(validate_uniqueness_of(:name)) }

    context 'with an unknown column' do
      subject(:report) { build(:report, columns: ['load_id', 'destroy']) }

      it { is_expected.not_to(be_valid) }
    end

    context 'with a broker-only column' do
      subject(:report) { build(:report, columns: ['total_cost']) }

      it { is_expected.to(be_valid) }
    end

    context 'with a column from another record type' do
      subject(:report) { build(:report, columns: ['first_name'], record_type: 'Contact') }

      it { is_expected.to(be_valid) }
    end

    context 'with a date attribute' do
      subject(:report) { build(:report, date_attribute: 'delivered_at') }

      it { is_expected.to(be_valid) }
    end

    context 'with an unknown date attribute' do
      subject(:report) { build(:report, date_attribute: 'load_id') }

      it { is_expected.not_to(be_valid) }
    end

    context 'with filters' do
      subject(:report) { build(:report, filters: { 'active' => true, 'load_id_eq' => '7', 'status_in' => ['delivered'] }) }

      it { is_expected.to(be_valid) }
    end

    context 'with an unknown filter' do
      subject(:report) { build(:report, filters: { 'destroy_eq' => '1' }) }

      it { is_expected.not_to(be_valid) }
    end

    context 'with a record type the creator cannot list' do
      subject(:report) { build(:report, columns: ['due_by'], record_type: 'Receivable') }

      it { is_expected.not_to(be_valid) }

      context 'when the creator is in accounts receivable' do
        before { create(:contact_role, contact: report.created_by.contact, role: :accounts_receivable) }

        it { is_expected.to(be_valid) }
        it { is_expected.to(validate_inclusion_of(:record_type).in_array(described_class::RECORD_TYPES)) }
      end
    end
  end

  describe '.record_types' do
    subject { Report::Runnable.record_types(user) }

    let(:user) { create(:broker_user) }

    it { is_expected.to(eq(Report::RECORD_TYPES - ['Receivable'])) }

    context 'when in accounts receivable' do
      before { create(:contact_role, contact: user.contact, role: :accounts_receivable) }

      it { is_expected.to(eq(Report::RECORD_TYPES)) }
    end
  end

  describe '.record_type_available?' do
    let(:user) { create(:broker_user) }

    it { expect(Report::Runnable.record_type_available?('Shipment', user)).to(be(true)) }
    it { expect(Report::Runnable.record_type_available?('Receivable', user)).to(be(false)) }
    it { expect(Report::Runnable.record_type_available?('User', user)).to(be(false)) }
  end

  describe '.blank_filter?' do
    it { expect(described_class.blank_filter?(false)).to(be(false)) }
    it { expect(described_class.blank_filter?('')).to(be(true)) }
    it { expect(described_class.blank_filter?([])).to(be(true)) }
    it { expect(described_class.blank_filter?(nil)).to(be(true)) }
  end

  describe '.find_runnable' do
    it { expect(described_class.find_runnable('freight-report')).to(be_a(Report::Preset)) }
    it { expect(described_class.find_runnable(create(:report).id)).to(be_a(described_class)) }
    it { expect { described_class.find_runnable(0) }.to(raise_error(ActiveRecord::RecordNotFound)) }
  end

  describe '#column_order' do
    subject(:report) { build(:report, column_order: ['status', 'load_id'], columns: ['load_id', 'pro', 'status']) }

    before { report.validate }

    it { expect(report.columns).to(eq(['status', 'load_id', 'pro'])) }
  end

  describe '#columns' do
    subject(:report) { build(:report, columns: ['', 'load_id', :status]) }

    it { expect(report.columns).to(eq(['load_id', 'status'])) }
  end

  describe '#copy_attributes' do
    subject(:report) { build(:report, from_days_ago: 3, name: 'Weekly', to_days_ago: 1) }

    it do
      expect(report.copy_attributes).to(include(from_days_ago: 3, name: 'Weekly (Copy)', record_type: report.record_type, to_days_ago: 1))
    end

    it { expect(report.copy_attributes).to(include(columns: report.columns, filters: report.filters)) }
  end

  describe '#date_attribute' do
    it { expect(build(:report, date_attribute: '').date_attribute).to(be_nil) }
  end

  describe '#date_attributes' do
    let(:user) { create(:root_broker_user) }

    it { expect(report.date_attributes(user)).to(include('created_at', 'delivered_at', 'picked_up_at')) }
    it { expect(report.date_attributes(user)).not_to(include('load_id')) }
  end

  describe '#date_range' do
    let(:today) { Date.new(2026, 10, 29) }

    it { expect(report.date_range(today)).to(eq([Date.new(2026, 10, 1), today])) }
    it { expect(report.date_range(today, from: '2026-10-05', to: '2026-10-09')).to(eq([Date.new(2026, 10, 5), Date.new(2026, 10, 9)])) }
    it { expect(report.date_range(today, from: 'garbage', to: '2026-10-09')).to(eq([Date.new(2026, 10, 1), Date.new(2026, 10, 9)])) }
  end

  describe '#default_date_range' do
    let(:today) { Date.new(2026, 10, 29) }

    it { expect(report.default_date_range(today)).to(eq([Date.new(2026, 10, 1), today])) }

    context 'with a remembered range' do
      subject(:report) { build(:report, from_days_ago: 10, to_days_ago: 6) }

      it { expect(report.default_date_range(today)).to(eq([Date.new(2026, 10, 19), Date.new(2026, 10, 23)])) }
    end
  end

  describe '#remember_date_range' do
    subject(:report) { create(:report) }

    let(:today) { Date.new(2026, 10, 22) }

    before { report.remember_date_range(Date.new(2026, 10, 12), Date.new(2026, 10, 16), today) }

    it { expect(report.reload).to(have_attributes(from_days_ago: 10, to_days_ago: 6)) }
    it { expect(report.reload.default_date_range(Date.new(2026, 10, 29))).to(eq([Date.new(2026, 10, 19), Date.new(2026, 10, 23)])) }

    it do
      expect { report.remember_date_range(Date.new(2026, 10, 12), Date.new(2026, 10, 16), today) }.not_to(change do
        report.reload.updated_at
      end)
    end

    context 'when the report is invalid' do
      before { report.columns = ['destroy'] }

      it { expect(report.remember_date_range(Date.new(2026, 10, 1), today, today)).to(be(false)) }
    end
  end

  describe '#date_range?' do
    it { expect(report.date_range?).to(be(false)) }
    it { expect(build(:report, date_attribute: 'created_at').date_range?).to(be(true)) }
  end

  describe '#exporter' do
    subject(:exporter) { report.exporter(user, limit: 1) }

    let(:report) { build(:report, columns: ['load_id', 'total_cost']) }
    let(:user) { create(:root_broker_user) }

    before { create_list(:shipment, 2) }

    it { expect(exporter.columns).to(eq(['load_id', 'total_cost'])) }
    it { expect(exporter.records.size).to(eq(1)) }
  end

  describe '#filename' do
    subject(:report) { build(:report, name: 'Weekly') }

    it { expect(report.filename(:csv, from: nil, to: nil)).to(match(/\AWeekly \d{4}-\d{2}-\d{2}T.+\.csv\z/)) }

    context 'with a date range' do
      subject(:report) { build(:report, date_attribute: 'created_at', name: 'Weekly') }

      it do
        expect(report.filename(:yaml, from: Date.new(2026, 10, 1),
                                      to: Date.new(2026, 10, 7))).to(eq('Weekly 2026-10-01 to 2026-10-07.yaml'))
      end
    end
  end

  describe '#filters' do
    subject(:report) { build(:report, filters: { active: 'true', load_id_eq: '', status_in: ['', 'delivered'] }) }

    it { expect(report.filters).to(eq({ 'active' => 'true', 'status_in' => ['delivered'] })) }
    it { expect(described_class.new.filters).to(eq({})) }

    it do
      expect(build(:report,
                   filters: {
                     invoiced_eq: false,
                     status_in: [false, nil]
                   }).filters).to(eq({ 'invoiced_eq' => false, 'status_in' => [false] }))
    end
  end

  describe '#headers' do
    it { expect(report.headers).to(eq({})) }
  end

  describe '#internal_columns' do
    subject(:report) { build(:report, columns: ['load_id', 'total_cost', 'broker_carrier.broker_customer.name']) }

    it { expect(report.internal_columns).to(eq(['total_cost', 'broker_carrier.broker_customer.name'])) }
  end

  describe '#preset?' do
    it { expect(report.preset?).to(be(false)) }
  end

  describe '#record_class' do
    it { expect(report.record_class).to(eq(Shipment)) }
    it { expect(build(:report, record_type: 'Contact').record_class).to(eq(Contact)) }
    it { expect(build(:report, record_type: 'User').record_class).to(be_nil) }
  end

  describe '#records' do
    subject { report.records(user, from:, to:).to_a }

    let(:broker_customer) { create(:broker_customer, :without_receivable_documents) }
    let(:date_attribute) { nil }
    let(:filters) { {} }
    let(:from) { Date.new(2026, 10, 1) }
    let(:report) { build(:report, date_attribute:, filters:) }
    let(:to) { Date.new(2026, 10, 31) }
    let(:user) { create(:root_broker_user) }

    let!(:delivered_in_month) { create(:shipment, created_at: Time.utc(2026, 10, 1, 6), delivered_at: Time.utc(2026, 10, 20)) }

    let!(:first_of_month) do
      create(:shipment, broker_customer:, created_at: Time.utc(2026, 10, 1, 7), delivered_at: Time.utc(2026, 9, 30))
    end

    let!(:last_of_month) { create(:shipment, created_at: Time.utc(2026, 11, 1, 6), delivered_at: nil) }

    let!(:next_month) { create(:shipment, created_at: Time.utc(2026, 11, 1, 7), delivered_at: nil) }

    it { is_expected.to(eq([delivered_in_month, first_of_month, last_of_month, next_month])) }

    context 'with a date attribute' do
      let(:date_attribute) { 'created_at' }

      it { is_expected.to(eq([first_of_month, last_of_month])) }

      context 'without a date range' do
        let(:from) { nil }
        let(:to) { nil }

        it { is_expected.to(eq([delivered_in_month, first_of_month, last_of_month, next_month])) }
      end
    end

    context 'with a delivered date attribute' do
      let(:date_attribute) { 'delivered_at' }

      it { is_expected.to(eq([delivered_in_month])) }
    end

    context 'with a customer filter' do
      let(:filters) { { 'broker_customer_customer_name_eq' => broker_customer.name } }

      it { is_expected.to(eq([first_of_month])) }
    end

    context 'with a search filter' do
      let(:filters) { { Shipment::SEARCH_PREDICATE.to_s => last_of_month.shipper_name } }

      it { is_expected.to(eq([last_of_month])) }
    end

    context 'with a scope filter' do
      let(:filters) { { 'delivered' => true } }

      it { is_expected.to(eq(Shipment.delivered.order(:id).to_a)) }
    end

    context 'with a sort filter' do
      let(:filters) { { 's' => 'created_at desc' } }

      it { is_expected.to(eq([next_month, last_of_month, first_of_month, delivered_in_month])) }
    end

    context 'with another record type' do
      let(:contact) { create(:contact, companyable: nil) }
      let(:report) { build(:report, columns: ['first_name'], filters: { 'first_name_eq' => contact.first_name }, record_type: 'Contact') }

      it { is_expected.to(eq([contact])) }
    end

    context 'with a record type the user cannot list' do
      let!(:receivable) { create(:receivable, shipment: first_of_month) }
      let(:report) { build(:report, columns: ['due_by'], record_type: 'Receivable') }
      let(:user) { create(:broker_user) }

      it { is_expected.to(be_empty) }

      context 'when the user is in accounts receivable' do
        before { create(:contact_role, contact: user.contact, role: :accounts_receivable) }

        it { is_expected.to(eq([receivable])) }
      end
    end

    context 'when the user only sees some customers' do
      let(:user) { create(:broker_user) }

      before do
        create(:broker_customer_sales_rep, broker_customer:, user:)
        create(:contact_role, contact: user.contact, role: :sales_rep)
      end

      it { is_expected.to(eq([first_of_month])) }
    end
  end
end
