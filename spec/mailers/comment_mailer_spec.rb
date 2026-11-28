require 'rails_helper'

RSpec.describe(CommentMailer) do
  describe '#created' do
    subject(:mail) { described_class.with(notification:, record: comment, recipient:).created }

    let(:comment) { create(:comment, contact:, discussion_topic: problem.discussion_topic) }
    let(:contact) { create(:contact, email: 'ada@example.com', first_name: 'Ada', last_name: 'Lovelace') }
    let(:notification) { CommentNotifier.with(record: comment).deliver(recipient).notifications.first }
    let(:problem) { create(:problem, title: 'Missing pickup') }
    let(:recipient) { create(:broker_user) }
    let(:subscription) { Subscription.find_or_initialize_by_token!(unsubscribe_token) }
    let(:unsubscribe_token) { Rack::Utils.parse_query(URI(unsubscribe_url).query)['token'] }
    let(:unsubscribe_url) { mail['List-Unsubscribe'].value.delete('<>') }

    before do
      create(:setting, key: 'name', value: 'Next TMS')
      create(:setting, key: 'robot_email', value: 'robot@example.com')
    end

    it { expect(mail.to).to(eq([recipient.email])) }
    it { expect(mail.reply_to).to(eq(['ada@example.com'])) }
    it { expect(mail.subject).to(include('Ada Lovelace', 'Missing pickup')) }
    it { expect(mail.body.encoded).to(include(comment.body, "/broker/shipments/#{problem.resolvable.load_id}/discussion")) }
    it { expect(mail.body.encoded).to(include(CGI.escapeHTML(unsubscribe_url))) }
    it { expect(mail['List-Unsubscribe-Post'].value).to(eq('List-Unsubscribe=One-Click')) }
    it { expect(subscription).to(have_attributes(contact: recipient.contact, record: problem.discussion_topic)) }
  end
end
