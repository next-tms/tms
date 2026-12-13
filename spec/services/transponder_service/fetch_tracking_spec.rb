require 'rails_helper'

RSpec.describe(TransponderService::FetchTracking) do
  let(:event) { { code: 'ARRIVED_AT_TERMINAL', date_time: { local_date_time: '2026-12-02 14:48:00' }, location: nil } }
  let(:response) { { events: [event] } }
  let(:shipment) { create(:shipment, broker_carrier: create(:broker_carrier)) }
  let(:tracked_at) { '2026-12-02 14:48:00' }
  let(:tracked_code) { 'arrived_at_terminal' }
  let(:tracking_event) { nil }

  before do
    allow(Sentry).to(receive(:capture_message))
    allow(TransponderService).to(receive(:query).and_return(response))
    tracking_event
    described_class.call(shipment)
  end

  describe '.call' do
    context 'with an unlocated event' do
      it { expect(Sentry).to(have_received(:capture_message)) }
      it { expect(shipment.tracking_events.reload).to(be_empty) }
    end

    context 'with an unlocated event that is already tracked' do
      let(:tracking_event) do
        create(
          :tracking_event,
          at: Time.find_zone('America/New_York').parse(tracked_at),
          event_code: tracked_code,
          shipment:,
          time_zone_name: 'America/New_York'
        )
      end

      it { expect(Sentry).not_to(have_received(:capture_message)) }

      context 'with only a local date' do
        let(:event) { { code: 'ARRIVED_AT_TERMINAL', date_time: { local_date: '2026-12-02' }, location: nil } }

        it { expect(Sentry).not_to(have_received(:capture_message)) }
      end

      context 'with another code' do
        let(:tracked_code) { 'departed' }

        it { expect(Sentry).to(have_received(:capture_message)) }
      end

      context 'with another date' do
        let(:event) { { code: 'ARRIVED_AT_TERMINAL', date_time: { local_date: '2026-12-03' }, location: nil } }

        it { expect(Sentry).to(have_received(:capture_message)) }
      end

      context 'with another time' do
        let(:tracked_at) { '2026-12-02 09:00:00' }

        it { expect(Sentry).to(have_received(:capture_message)) }
      end

      context 'without a time' do
        let(:event) { { code: 'ARRIVED_AT_TERMINAL', date_time: nil, location: nil } }

        it { expect(Sentry).to(have_received(:capture_message)) }
      end
    end
  end
end
