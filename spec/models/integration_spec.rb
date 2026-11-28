require 'rails_helper'

RSpec.describe Integration do
  subject(:record) { build(:integration) }

  describe '.enabled?' do
    subject { described_class.enabled?(:quickbooks) }

    context 'with a connected integration of the kind' do
      before { create(:integration) }

      it { is_expected.to be(true) }
    end

    context 'with a connected integration of another kind' do
      before { create(:integration, :wave) }

      it { is_expected.to be(false) }
    end

    context 'without integrations' do
      it { is_expected.to be(false) }
    end
  end

  describe 'only one connected accounting integration' do
    let!(:other_record) { create(:integration) }

    it { is_expected.not_to be_valid }
    it { expect(record.tap(&:valid?).errors[:base]).to include('another accounting integration is already connected') }
  end
end
