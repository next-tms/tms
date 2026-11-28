require 'rails_helper'

RSpec.describe(BrokerCarrierPolicy) do
  let(:policy) { described_class.new(broker_carrier, authorizable:) }
  let!(:other_broker_carrier) { create(:broker_carrier) }
  let(:broker_carrier) { create(:broker_carrier) }

  it_behaves_like 'authorized_attributable_policy'

  describe '.lookup_alias' do
    it { expect(described_class.lookup_alias(:index?)).to(eq(:broker?)) }
    it { expect(described_class.lookup_alias(:view_internal_notes?)).to(eq(:broker?)) }
    it { expect(described_class.lookup_alias(:view_markup?)).to(eq(:broker?)) }
  end

  describe '#apply_scope' do
    subject { policy.apply_scope(BrokerCarrier.where(id: [broker_carrier.id, other_broker_carrier.id]), type: :active_record_relation) }

    context 'when authorizable.broker?' do
      let(:authorizable) { build(:broker_user) }

      it { is_expected.to(contain_exactly(broker_carrier, other_broker_carrier)) }
    end

    context 'when authorizable.carrier?' do
      let(:authorizable) { build(:carrier_user, companyable: broker_carrier.carrier) }

      it { is_expected.to(contain_exactly(broker_carrier)) }
    end

    context 'when authorizable.customer?' do
      let(:authorizable) { build(:customer_user) }

      it { is_expected.to(be_empty) }
    end
  end

  describe '#index?' do
    subject { policy.apply(:index?) }

    context 'when authorizable.broker?' do
      let(:authorizable) { build(:broker_user) }

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable.customer?' do
      let(:authorizable) { build(:customer_user) }

      it { is_expected.to(be(false)) }
    end
  end

  describe '#manage?' do
    subject { policy.apply(:manage?) }

    let(:authorizable) { create(:broker_user) }
    let(:contact_roles) { [] }

    before { contact_roles.each { |role| create(:contact_role, contact: authorizable.contact, role:) } }

    it { is_expected.to(be(false)) }

    context 'when any_role?(:accounts_payable)' do
      let(:contact_roles) { %i[accounts_payable] }

      it { is_expected.to(be(true)) }
    end

    context 'when any_role?(:carrier_relations)' do
      let(:contact_roles) { %i[carrier_relations] }

      it { is_expected.to(be(true)) }
    end

    context 'when any_role?(:dispatch)' do
      let(:contact_roles) { %i[dispatch] }

      it { is_expected.to(be(false)) }
    end

    context 'when any_role?(:root)' do
      let(:contact_roles) { %i[root] }

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable.customer?' do
      let(:authorizable) { create(:customer_user) }

      it { is_expected.to(be(false)) }
    end
  end

  describe '#view?' do
    subject { policy.apply(:view?) }

    context 'when authorizable.broker?' do
      let(:authorizable) { build(:broker_user) }

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable.carrier? for another carrier' do
      let(:authorizable) { build(:carrier_user, companyable: other_broker_carrier.carrier) }

      it { is_expected.to(be(false)) }
    end

    context 'when authorizable.carrier? for the broker carrier' do
      let(:authorizable) { build(:user, companyable: broker_carrier.carrier) }

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable.customer?' do
      let(:authorizable) { build(:customer_user) }

      it { is_expected.to(be(true)) }
    end
  end

  describe '#view_markup?' do
    subject { policy.apply(:view_markup?) }

    context 'when authorizable.broker?' do
      let(:authorizable) { build(:broker_user) }

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable.carrier? for the broker carrier' do
      let(:authorizable) { build(:user, companyable: broker_carrier.carrier) }

      it { is_expected.to(be(false)) }
    end
  end
end
