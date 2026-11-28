require 'rails_helper'

RSpec.describe(PaymentPolicy) do
  let(:authorizable) { create(:broker_user).tap { |broker_user| broker_user.add_role(:accounts_payable) } }
  let(:payment) { create(:payment) }
  let(:policy) { described_class.new(payment, authorizable:) }

  describe '.lookup_alias' do
    it { expect(described_class.lookup_alias(:index?)).to(eq(:manage?)) }
    it { expect(described_class.lookup_alias(:show?)).to(eq(:manage?)) }
    it { expect(described_class.lookup_alias(:view?)).to(eq(:manage?)) }
  end

  describe '#apply_scope' do
    subject { policy.apply_scope(Payment.all, type: :active_record_relation) }

    it { is_expected.to(contain_exactly(payment)) }

    context 'when Wave Accounting is connected' do
      before { create(:integration, :wave) }

      it { is_expected.to(be_empty) }
    end

    context 'with a broker user' do
      let(:authorizable) { create(:broker_user) }

      it { is_expected.to(be_empty) }
    end

    context 'with a carrier user' do
      let(:authorizable) { create(:carrier_user, companyable: payment.broker_carrier.carrier) }

      it { is_expected.to(be_empty) }
    end
  end

  describe '#manage?' do
    subject { policy.apply(:manage?) }

    it { is_expected.to(be(true)) }

    context 'when QuickBooks Online is connected' do
      before { create(:integration) }

      it { is_expected.to(be(true)) }
    end

    context 'when Wave Accounting is connected' do
      before { create(:integration, :wave) }

      it { is_expected.to(be(false)) }
    end

    context 'with a broker user' do
      let(:authorizable) { create(:broker_user) }

      it { is_expected.to(be(false)) }
    end

    context 'with a carrier user' do
      let(:authorizable) { create(:carrier_user, companyable: payment.broker_carrier.carrier) }

      it { is_expected.to(be(false)) }
    end

    context 'with a customer user' do
      let(:authorizable) { create(:customer_user) }

      it { is_expected.to(be(false)) }
    end

    context 'with a root user' do
      let(:authorizable) { create(:root_broker_user) }

      it { is_expected.to(be(true)) }
    end
  end

  describe '#view?' do
    subject { policy.apply(:view?) }

    it { is_expected.to(be(true)) }

    context 'when Wave Accounting is connected' do
      before { create(:integration, :wave) }

      it { is_expected.to(be(false)) }
    end
  end
end
