require 'rails_helper'

RSpec.describe(Contact) do
  it_behaves_like 'authorized_attributable'

  describe '.active' do
    subject { described_class.active }

    let!(:active_user) { create(:broker_user) }
    let!(:contact_without_user) { create(:contact) }
    let!(:deactivated_user) { create(:broker_user, deactivated: true) }

    it { is_expected.to(include(active_user.contact, contact_without_user)) }
    it { is_expected.not_to(include(deactivated_user.contact)) }
  end

  describe 'relationships' do
    it { is_expected.to(have_many(:contact_roles)) }
    it { is_expected.to(have_many(:document_preferences)) }
  end

  describe '#role?' do
    subject { contact.role?(role) }

    let(:broker_customer) { create(:broker_customer) }
    let(:contact) { create(:contact, companyable: broker_customer) }
    let(:role) { 'accounts_payable' }

    it { is_expected.to(be(false)) }

    context 'when the receivables contact' do
      let(:contact) { create(:contact, broker_customer_as_receivables_contact: broker_customer, companyable: broker_customer) }

      it { is_expected.to(be(true)) }

      context 'with a symbol' do
        let(:role) { :accounts_payable }

        it { is_expected.to(be(true)) }
      end
    end
  end

  describe 'unique email index' do
    before { create(:contact, companyable: nil, email: 'staff@acme.test') }

    it { expect { build(:contact, companyable: nil, email: 'staff@acme.test').save(validate: false) }.to(raise_error(ActiveRecord::RecordNotUnique)) }

    it do
      expect { build_list(:contact, 2, companyable: nil, email: nil).each { |contact| contact.save!(validate: false) } }.not_to(raise_error)
    end
  end
end
