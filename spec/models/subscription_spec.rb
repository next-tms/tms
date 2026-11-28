require 'rails_helper'

RSpec.describe(Subscription) do
  let(:contact) { create(:contact) }
  let(:discussion_topic) { create(:problem).discussion_topic }

  describe '.find_or_initialize_by_token!' do
    subject(:find_or_initialize) { described_class.find_or_initialize_by_token!(token) }

    let(:token) { described_class.new(contact:, record: discussion_topic).token }

    it { is_expected.to(have_attributes(contact:, new_record?: true, record: discussion_topic)) }

    context 'with an existing subscription' do
      let!(:subscription) { discussion_topic.subscriptions.create!(contact:) }

      it { is_expected.to(eq(subscription)) }
    end

    context 'with a tampered token' do
      let(:token) { "#{described_class.new(contact:, record: discussion_topic).token}x" }

      it { expect { find_or_initialize }.to(raise_error(ActiveSupport::MessageVerifier::InvalidSignature)) }
    end
  end

  describe '#activate!' do
    let(:subscription) { discussion_topic.subscriptions.create!(canceled_at: Time.current, contact:) }

    before { subscription.activate! }

    it { expect(subscription.reload.canceled_at).to(be_nil) }
  end

  describe '#cancel!' do
    let(:subscription) { discussion_topic.subscriptions.new(contact:) }

    before { subscription.cancel! }

    it { expect(subscription.reload.canceled_at).to(be_present) }
  end

  describe '#token' do
    subject(:token) { described_class.new(contact:, record: discussion_topic).token }

    it { expect(described_class.verifier.verify(token)).to(eq([contact.id, discussion_topic.id, 'DiscussionTopic'])) }
  end

  describe 'relationships' do
    it { is_expected.to(belong_to(:contact)) }
    it { is_expected.to(belong_to(:record)) }
  end
end
