require 'rails_helper'

RSpec.describe(Comment) do
  let(:author) { create(:broker_user) }
  let(:discussion_topic) { problem.discussion_topic }
  let(:problem) { create(:problem) }
  let(:subscriber) { create(:broker_user) }

  before do
    problem.discussion.subscriptions.create!(contact: author.contact)
    problem.discussion.subscriptions.create!(contact: subscriber.contact)
  end

  describe '#recipients' do
    subject { build(:comment, contact: author.contact, discussion_topic:).recipients }

    it { is_expected.to(include(subscriber)) }
    it { is_expected.not_to(include(author)) }
  end

  describe 'callbacks' do
    before { create(:comment, contact: author.contact, discussion_topic:) }

    it { expect(CommentNotifier.count).to(eq(1)) }
    it { expect(Noticed::Notification.where(recipient: author)).to(be_empty) }
    it { expect(Noticed::Notification.where(recipient: subscriber).count).to(eq(1)) }
  end

  describe 'relationships' do
    it { is_expected.to(belong_to(:contact)) }
    it { is_expected.to(belong_to(:discussion_topic)) }
    it { is_expected.to(validate_presence_of(:body).presence) }
  end
end
