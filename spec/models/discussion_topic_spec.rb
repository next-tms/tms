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

    let(:canceled_contact) { create(:contact, companyable: nil) }
    let(:commenter) { create(:contact, companyable: create(:broker_customer)) }
    let(:customer_contact) { create(:contact, companyable: create(:broker_customer)) }
    let(:deactivated_contact) { create(:broker_user, deactivated: true).contact }
    let(:discussion_subscriber) { create(:contact, companyable: nil) }
    let(:discussion_topic) { problem.discussion_topic }
    let(:opted_in_contact) { create(:contact, companyable: create(:broker_customer)) }
    let(:problem) { create(:problem) }

    before do
      [canceled_contact, customer_contact, deactivated_contact, discussion_subscriber].each do |contact|
        problem.discussion.subscriptions.create!(contact:)
      end
      create(:comment, contact: commenter, discussion_topic:)
      discussion_topic.subscriptions.create!(canceled_at: Time.current, contact: canceled_contact)
      discussion_topic.subscriptions.create!(contact: opted_in_contact)
    end

    it { is_expected.to(include(commenter, discussion_subscriber, opted_in_contact)) }
    it { is_expected.not_to(include(canceled_contact)) }
    it { is_expected.not_to(include(customer_contact)) }
    it { is_expected.not_to(include(deactivated_contact)) }
  end

  describe 'relationships' do
    it { is_expected.to(belong_to(:discussion)) }
    it { is_expected.to(belong_to(:topic)) }
    it { is_expected.to(have_many(:comments).dependent(:destroy)) }
  end
end
