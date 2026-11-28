require 'rails_helper'

RSpec.describe(ContactPolicy) do
  let(:policy) { described_class.new(Contact, authorizable:) }

  it_behaves_like 'authorized_attributable_policy'

  describe '.lookup_alias' do
    it { expect(described_class.lookup_alias(:index?)).to(eq(:broker?)) }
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
end
