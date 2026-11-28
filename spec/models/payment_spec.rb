require 'rails_helper'

RSpec.describe(Payment) do
  let(:payment) { create(:payment) }

  before do
    create(:payment_transaction, balance_cents: 1_000, paid_cents: 400, payment:, shipment: create(:shipment, carrier_cost: Money.new(900)))
    create(:payment_transaction, balance_cents: 500, paid_cents: 100, payment:, shipment: create(:shipment, carrier_cost: Money.new(300)))
  end

  describe '#balance' do
    it { expect(payment.balance).to(eq(Money.new(1_500))) }
  end

  describe '#overdue?' do
    let(:due_on) { 2.days.ago.to_date }
    let(:record) { described_class.new(due_on:) }

    before { create(:setting, key: 'time_zone_name', value: 'America/Los_Angeles') }

    it { expect(record).to(be_overdue) }

    context 'when due_on is in the future' do
      let(:due_on) { 2.days.from_now.to_date }

      it { expect(record).not_to(be_overdue) }
    end

    context 'when paid' do
      before { record.paid_on = Date.current }

      it { expect(record).not_to(be_overdue) }
    end
  end

  describe '#paid' do
    it { expect(payment.paid).to(eq(Money.new(500))) }
  end

  describe '#shipment_carrier_costs' do
    it { expect(payment.shipment_carrier_costs).to(eq(Money.new(1_200))) }
  end

  describe '#to_accounting_bill_payment' do
    let(:accounting_account) { instance_double(Accounting::Account, name: 'Operating') }
    let(:bank) { create(:bank, accounting_account_id: '35') }

    before do
      payment.broker_carrier.update!(accounting_vendor_id: '7')
      payment.update!(bank:)
      allow(bank).to(receive(:accounting_account).and_return(accounting_account))
      allow(payment).to(receive(:accounting_bill_payment_line_items).and_return([]))
    end

    it { expect(payment.to_accounting_bill_payment.total).to(eq(Money.new(500))) }
  end
end
