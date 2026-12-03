require 'rails_helper'

RSpec.describe(TrackingEventNotifier) do
  let(:notifier) { described_class.new(params: { shipment: }, record: tracking_event) }
  let(:shipment) { create(:shipment) }
  let(:tracking_event) { create(:tracking_event, event_code: 'picked_up', shipment:) }

  describe '#mailer_class' do
    it { expect(notifier.mailer_class).to(eq(TrackingEventMailer)) }
  end

  describe '#mailer_method' do
    it { expect(notifier.mailer_method).to(eq(:created)) }
  end

  describe '#mailer_params' do
    it { expect(notifier.mailer_params).to(eq({})) }
  end

  describe '#message' do
    it { expect(notifier.message).to(include(shipment.load_id.to_s, I18n.t('events.picked_up'))) }
    it { expect(notifier.message).not_to(include('Translation missing')) }
  end

  describe '#notification_subject' do
    it { expect(notifier.notification_subject).to(eq(notifier.message)) }
  end

  describe '#notification_type' do
    it { expect(notifier.notification_type).to(eq('tracking_event:created')) }
  end

  describe '#raw_content' do
    it { expect(notifier.raw_content).to(include(notifier.message, notifier.url)) }
  end

  describe '#url' do
    it { expect(notifier.url).to(eq("/broker/shipments/#{shipment.load_id}/tracking")) }
  end
end
