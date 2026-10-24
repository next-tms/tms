require 'rails_helper'

shared_examples_for 'authorized_attributable_policy' do
  let(:authorizable) { create(:user, companyable:) }
  let(:companyable) { nil }
  let(:policy) { described_class.new(record, authorizable:) }
  let(:record) { build(described_class.name.delete_suffix('Policy').underscore.to_sym) }

  broker_attributes = described_class::BROKER_ATTRIBUTES + described_class::BROKER_METHODS
  customer_attributes = described_class::CUSTOMER_ATTRIBUTES + described_class::CUSTOMER_METHODS

  describe '#view_attribute?' do
    context 'when broker?' do
      (broker_attributes + customer_attributes).each { |attribute| it { expect(policy.view_attribute?(attribute)).to(be(true)) } }

      it { expect(policy.view_attribute?(:unknown)).to(be(false)) }
    end

    context 'when carrier?' do
      let(:companyable) { create(:carrier) }

      (broker_attributes + customer_attributes).each { |attribute| it { expect(policy.view_attribute?(attribute)).to(be(false)) } }
    end

    context 'when customer?' do
      let(:companyable) { create(:broker_customer) }

      broker_attributes.each { |attribute| it { expect(policy.view_attribute?(attribute)).to(be(false)) } }

      customer_attributes.each { |attribute| it { expect(policy.view_attribute?(attribute.to_s)).to(be(true)) } }
    end
  end
end
