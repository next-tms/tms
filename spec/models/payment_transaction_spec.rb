require 'rails_helper'

RSpec.describe(PaymentTransaction) do
  let(:broker_carrier) { create(:broker_carrier, carrier:) }
  let(:carrier) { create(:carrier, :saia, name: 'Saia') }
  let(:payment_transaction) { build(:payment_transaction, broker_carrier:, paid_cents: 12_345, shipment:) }
  let(:shipment) { create(:shipment, broker_carrier:, load_id: 42, pro: '12345678901') }

  before { create(:setting, key: 'name', value: 'Acme Freight') }

  it_behaves_like 'monetized sums', :balance, :paid

  describe '.ransackable_associations' do
    it { expect(described_class.ransackable_associations).to(eq(['shipment'])) }
  end

  describe '.ransackable_attributes' do
    it { expect(described_class.ransackable_attributes).to(include('id', 'legacy_load_id', 'notes')) }
    it { expect(described_class.ransackable_attributes).not_to(include('balance_cents', 'paid_cents')) }
  end

  describe '#accounting_bill_line_item' do
    let(:line_item) { payment_transaction.__send__(:accounting_bill_line_item) }

    it { expect(line_item).to(have_attributes(amount: 123.45, kind: :account_based_expense)) }
    it { expect(line_item.description).to(eq("Shipping (Acme Freight Load 42 / Saia #{I18n.t('documents.shipment.pro')} 12345678901)")) }
  end

  describe '#accounting_bill_mailing_address' do
    let(:address) { payment_transaction.__send__(:accounting_bill_mailing_address) }

    it { expect(address).to(have_attributes(city: 'Dallas', line1: 'Saia', line2: 'PO Box 730532')) }

    context 'when the account has its own check mailing address' do
      let(:broker_carrier) { create(:broker_carrier, carrier:, check_mailing_address: create(:address, street: '9 Own St')) }

      it { expect(address.line2).to(eq('9 Own St')) }
    end

    context 'when there is no check mailing address' do
      let(:carrier) { create(:carrier) }

      it { expect(address).to(be_nil) }
    end
  end

  describe '#attach_dsdc_documents' do
    let(:payment_transaction) { create(:payment_transaction) }
    let(:pod) { { content_type: 'application/pdf', filename: 'pod.pdf', io: StringIO.new('%PDF-1.4'), metadata: { document_type: 'POD' } } }

    before { payment_transaction.attach_dsdc_documents([pod]) }

    it { expect(payment_transaction.dsdc_documents).to(be_attached) }
    it { expect(payment_transaction.shipment.carrier_pod.blob).to(eq(payment_transaction.dsdc_documents.sole.blob)) }
  end

  describe '#paid?' do
    it { expect(payment_transaction.paid?).to(be(false)) }

    context 'when the payment is paid' do
      before { allow(payment_transaction).to(receive(:payment).and_return(instance_double(Payment, paid?: true))) }

      it { expect(payment_transaction.paid?).to(be(true)) }
    end
  end

  describe '#shipment_load_id' do
    it { expect(payment_transaction.shipment_load_id).to(eq(42)) }

    context 'when there is no shipment' do
      let(:shipment) { nil }

      it { expect(payment_transaction.shipment_load_id).to(be_nil) }
    end
  end

  describe '#variance' do
    let(:payment_transaction) { build(:payment_transaction, balance_cents: 1_000, shipment:) }
    let(:shipment) { build(:shipment, carrier_cost: Money.new(900)) }

    it { expect(payment_transaction.variance).to(eq(Money.new(100))) }

    context 'when there is no shipment' do
      let(:shipment) { nil }

      it { expect(payment_transaction.variance).to(eq(Money.zero)) }
    end
  end

  describe 'callbacks' do
    before do
      create(:integration)
      payment_transaction.save!
    end

    it { expect { payment_transaction.update!(notes: 'Other') }.to have_enqueued_job(PushPaymentTransactionToAccountingJob) }

    it do
      expect { payment_transaction.update!(accounting_bill_id: '123') }.not_to have_enqueued_job(PushPaymentTransactionToAccountingJob)
    end
  end

  describe 'validations' do
    let(:carrier) { payment_transaction.broker_carrier.carrier }
    let(:other_account) { create(:broker_carrier, broker_customer: create(:broker_customer), carrier:) }
    let(:payment_transaction) { create(:payment_transaction, dsdc_unique_id: 'INV-1') }

    it { expect(build(:payment_transaction, broker_carrier: payment_transaction.broker_carrier, dsdc_unique_id: 'INV-1')).not_to(be_valid) }
    it { expect(build(:payment_transaction, dsdc_unique_id: 'INV-1')).to(be_valid) }
    it { expect(build(:payment_transaction, broker_carrier: payment_transaction.broker_carrier, dsdc_unique_id: nil)).to(be_valid) }
    it { expect(build(:payment_transaction, broker_carrier: other_account, dsdc_unique_id: 'INV-1')).not_to(be_valid) }
    it { expect(payment_transaction).to(be_valid) }

    context 'when the unique ID changes' do
      before do
        allow(Carrier).to(receive(:lock).and_call_original)
        payment_transaction.update!(dsdc_unique_id: 'INV-3')
      end

      it { expect(Carrier).to(have_received(:lock).at_least(:once)) }
    end

    context 'when a bill moves to an account of a carrier that already has the unique ID' do
      let(:moved) { create(:payment_transaction, dsdc_unique_id: 'INV-1') }

      before { moved.broker_carrier = other_account }

      it { expect(moved).not_to(be_valid) }
    end

    context 'when another account already shares the unique ID' do
      let(:duplicate) { build(:payment_transaction, broker_carrier: other_account, dsdc_unique_id: 'INV-1') }

      before { duplicate.save!(validate: false) }

      it { expect(duplicate.tap { |record| record.notes = 'Paid by check' }).to(be_valid) }
      it { expect(duplicate.tap { |record| record.dsdc_unique_id = 'INV-2' }).to(be_valid) }
    end
  end
end
