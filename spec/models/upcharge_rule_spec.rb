require 'rails_helper'

RSpec.describe(UpchargeRule) do
  subject(:upcharge_rule) { build(:upcharge_rule, broker_customer: build(:broker_customer), packaging_code:) }

  let(:packaging_code) { 'pallet' }

  describe '#packaging' do
    it { expect(upcharge_rule.packaging).to(eq(Transponder::ORM::Packaging.find('pallet'))) }
  end

  describe 'validations' do
    it { is_expected.to(validate_presence_of(:packaging_code)) }

    context 'with an unknown packaging code' do
      let(:packaging_code) { 'carton' }

      it { is_expected.not_to(be_valid) }
    end
  end
end
