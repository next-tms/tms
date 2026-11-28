require 'rails_helper'

RSpec.describe(CommentNotifier) do
  let(:comment) { create(:comment, contact:, discussion_topic: problem.discussion_topic) }
  let(:contact) { create(:contact, first_name: 'Ada', last_name: 'Lovelace') }
  let(:notifier) { described_class.new(record: comment) }
  let(:problem) { create(:problem, title: 'Missing pickup') }

  describe '#mailer_class' do
    it { expect(notifier.mailer_class).to(eq(CommentMailer)) }
  end

  describe '#mailer_method' do
    it { expect(notifier.mailer_method).to(eq(:created)) }
  end

  describe '#mailer_params' do
    it { expect(notifier.mailer_params).to(eq({})) }
  end

  describe '#message' do
    it { expect(notifier.message).to(include('Ada Lovelace', 'Missing pickup')) }
  end

  describe '#notification_subject' do
    it { expect(notifier.notification_subject).to(eq(notifier.message)) }
  end

  describe '#notification_type' do
    it { expect(notifier.notification_type).to(eq('comment:created')) }
  end

  describe '#raw_content' do
    it { expect(notifier.raw_content).to(include(notifier.message, comment.body, notifier.url)) }
  end

  describe '#url' do
    it { expect(notifier.url).to(eq("/broker/shipments/#{problem.resolvable.load_id}/discussion")) }
  end
end
