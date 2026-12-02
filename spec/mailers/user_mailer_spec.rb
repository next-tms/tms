require 'rails_helper'

RSpec.describe(UserMailer) do
  describe('._helpers') do
    subject { described_class._helpers }

    it { is_expected.to(include(ApplicationHelper)) }
    it { is_expected.to(include(DateTimeHelper)) }
  end

  describe '#dispatcher_id' do
    subject(:mail) { described_class.with(actor:, recipient:, shipment:).dispatcher_id }

    let(:actor) { create(:broker_user) }
    let(:recipient) { create(:broker_user) }
    let(:shipment) { create(:shipment, updated_by: create(:broker_user)) }

    before do
      create(:setting, key: 'name', value: 'Acme Freight')
      create(:setting, key: 'robot_email', value: 'robot@acme.test')
    end

    it { expect(mail.body.encoded).to(include("assigned to you by #{actor.full_name}")) }
  end

  describe '#new_shipment' do
    subject(:mail) { described_class.with(actor:, recipient:, shipment:).new_shipment }

    let(:actor) { create(:broker_user) }
    let(:recipient) { create(:broker_user) }
    let(:shipment) { create(:shipment, updated_by: create(:broker_user)) }
    let(:subscription) { Subscription.find_or_initialize_by_token!(unsubscribe_token) }
    let(:unsubscribe_token) { Rack::Utils.parse_query(URI(unsubscribe_url).query)['token'] }
    let(:unsubscribe_url) { mail['List-Unsubscribe'].value.delete('<>') }

    before do
      create(:setting, key: 'name', value: 'Acme Freight')
      create(:setting, key: 'robot_email', value: 'robot@acme.test')
    end

    it { expect(mail.reply_to).to(eq([actor.email])) }
    it { expect(mail.subject).to(eq("#{actor.full_name} Entered Load #{shipment.load_id}")) }
    it { expect(mail.body.encoded).to(include(CGI.escapeHTML(unsubscribe_url))) }
    it { expect(subscription).to(have_attributes(contact: recipient.contact, record: shipment.discussion)) }

    context 'when actor is blank' do
      let(:actor) { nil }

      it { expect(mail.reply_to).to(eq(['robot@acme.test'])) }
      it { expect(mail.subject).to(eq("Robot Entered Load #{shipment.load_id}")) }
    end
  end

  describe '#send_welcome' do
    subject(:mail) { described_class.send_welcome(user) }

    let(:user) { create(:customer_user) }

    before do
      create(:setting, key: 'customer_service_email', value: 'help@acme.test')
      create(:setting, key: 'name', value: 'Acme Freight')
      create(:setting, key: 'robot_email', value: 'robot@acme.test')
    end

    it { expect(mail.from).to(eq(['robot@acme.test'])) }
    it { expect(mail.reply_to).to(eq(['help@acme.test'])) }
    it { expect(mail.subject).to(eq('Welcome to Acme Freight')) }
    it { expect(mail.body.encoded).to(include('Welcome to Acme Freight.')) }
  end
end
