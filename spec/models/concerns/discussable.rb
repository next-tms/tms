require 'rails_helper'
require 'spec_helper'

shared_examples_for 'discussable' do
  let(:record) { build(described_class.name.underscore.to_sym) }

  describe 'relationships' do
    it { expect(record).to(have_many(:discussion_topics)) }
    it { expect(record).to(have_many(:comments).through(:discussion_topics)) }
    it { expect(record).to(have_one(:discussion).dependent(:destroy)) }
  end

  describe 'included methods' do
    it { expect(record).to(respond_to(:discussable?)) }
    it { expect(record).to(respond_to(:eligible_discussable_contacts)) }
  end

  describe 'when created' do
    subject { record.discussion.subscriptions.map(&:contact) }

    let(:active_contact) { create(:contact) }
    let(:deactivated_contact) { create(:broker_user, deactivated: true).contact }
    let(:eligible_contacts) { Contact.where(id: [active_contact, deactivated_contact]) }

    before do
      allow(record).to(receive(:eligible_discussable_contacts).and_return(eligible_contacts))
      record.save!
    end

    it { is_expected.to(contain_exactly(active_contact)) }
    it { expect(record.discussion).to(be_persisted) }
  end

  describe 'when initialized' do
    it 'builds an associated Discussion' do
      expect(record.discussion).not_to(be_nil)
    end
  end
end
