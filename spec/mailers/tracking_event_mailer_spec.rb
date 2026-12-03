require 'rails_helper'

RSpec.describe(TrackingEventMailer) do
  describe '#created' do
    subject(:mail) { described_class.with(notification:, record: tracking_event, recipient:).created }

    let(:notification) { TrackingEventNotifier.with(record: tracking_event, shipment:).deliver(recipient).notifications.first }
    let(:recipient) { create(:broker_user) }
    let(:shipment) { create(:shipment) }
    let(:subscription) { Subscription.find_or_initialize_by_token!(unsubscribe_token) }
    let(:tracking_event) { create(:tracking_event, :unapproved, city: 'Fremont', shipment:) }
    let(:unsubscribe_token) { Rack::Utils.parse_query(URI(unsubscribe_url).query)['token'] }
    let(:unsubscribe_url) { mail['List-Unsubscribe'].value.delete('<>') }

    before do
      create(:setting, key: 'name', value: 'Next TMS')
      create(:setting, key: 'robot_email', value: 'robot@example.com')
    end

    it { expect(mail.to).to(eq([recipient.email])) }
    it { expect(mail.subject).to(eq(notification.event.message)) }
    it { expect(mail.body.encoded).to(include('Fremont', "/broker/shipments/#{shipment.load_id}/tracking")) }
    it { expect(mail.body.encoded).to(include(CGI.escapeHTML(unsubscribe_url))) }
    it { expect(mail['List-Unsubscribe-Post'].value).to(eq('List-Unsubscribe=One-Click')) }
    it { expect(subscription).to(have_attributes(contact: recipient.contact, record: shipment.discussion)) }
  end
end
