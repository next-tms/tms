require 'rails_helper'

RSpec.describe(DiscussionTopic) do
  describe '.comments' do
    subject { described_class.where(id: discussion_topic).comments }

    let(:comment) { create(:comment) }
    let(:discussion_topic) { comment.discussion_topic }

    before { create(:comment) }

    it { is_expected.to(contain_exactly(comment)) }
  end

  describe '.subscriptions' do
    subject { described_class.where(id: discussion_topic).subscriptions }

    let(:discussion_topic) { create(:problem).discussion_topic }
    let!(:subscription) { discussion_topic.subscriptions.create!(contact: create(:contact)) }

    before { create(:problem).discussion_topic.subscriptions.create!(contact: create(:contact)) }

    it { is_expected.to(contain_exactly(subscription)) }
  end

  describe '#subscribers' do
    subject { discussion_topic.subscribers }

    let(:broker_commenter) { create(:contact, companyable: nil) }
    let(:broker_opted_in_contact) { create(:contact, companyable: nil) }
    let(:canceled_contact) { create(:contact, companyable: nil) }
    let(:customer_commenter) { create(:contact, companyable: create(:broker_customer)) }
    let(:customer_contact) { create(:contact, companyable: create(:broker_customer)) }
    let(:customer_opted_in_contact) { create(:contact, companyable: create(:broker_customer)) }
    let(:deactivated_contact) { create(:broker_user, deactivated: true).contact }
    let(:discussion_subscriber) { create(:contact, companyable: nil) }
    let(:discussion_topic) { problem.discussion_topic }
    let(:problem) { create(:problem) }

    before do
      [canceled_contact, customer_contact, deactivated_contact, discussion_subscriber].each do |contact|
        problem.discussion.subscriptions.create!(contact:)
      end
      [broker_commenter, customer_commenter].each { |contact| create(:comment, contact:, discussion_topic:) }
      [broker_opted_in_contact, customer_opted_in_contact].each { |contact| discussion_topic.subscriptions.create!(contact:) }
      discussion_topic.subscriptions.create!(canceled_at: Time.current, contact: canceled_contact)
    end

    it { is_expected.to(include(broker_commenter, broker_opted_in_contact, discussion_subscriber)) }
    it { is_expected.not_to(include(canceled_contact)) }
    it { is_expected.not_to(include(customer_commenter, customer_contact, customer_opted_in_contact)) }
    it { is_expected.not_to(include(deactivated_contact)) }

    context 'when the contact scope is any' do
      before { discussion_topic.update!(contact_scope: :any) }

      it { is_expected.to(include(broker_commenter, customer_commenter, customer_opted_in_contact)) }
    end
  end

  describe 'relationships' do
    it { is_expected.to(belong_to(:discussion)) }
    it { is_expected.to(belong_to(:topic)) }
    it { is_expected.to(have_many(:comments).dependent(:destroy)) }
  end
end
