require 'rails_helper'

RSpec.describe(TrackingEvent) do
  it_behaves_like 'discussable_topic'

  describe '#build_discussable_topic?' do
    subject { build(:tracking_event, event_code:) }

    let(:event_code) { 'pickup_scheduled' }

    it { is_expected.not_to(be_build_discussable_topic) }

    context 'when the event code is in TrackingEvent::DISCUSSABLE_EVENT_CODES' do
      let(:event_code) { 'departed' }

      it { is_expected.to(be_build_discussable_topic) }
    end
  end

  describe '#contact_scope' do
    subject { build(:tracking_event, event_code:).contact_scope }

    let(:event_code) { 'departed' }

    it { is_expected.to(eq(:any)) }

    context 'when the event is lost' do
      let(:event_code) { 'lost' }

      it { is_expected.to(eq(:broker)) }
    end
  end

  describe '#country' do
    let(:record) { build(:tracking_event) }

    it { expect(record.country).to(equal(Grid::ORM::Country.find('US'))) }
  end

  describe '#discussable_topic_description' do
    subject { record.discussable_topic_description }

    let(:record) { build(:tracking_event, city: 'Fremont', event_code: 'departed') }

    before { allow(I18n).to(receive(:t).and_call_original) }

    it { is_expected.to(include(Shipment.model_name.human, 'Fremont')) }
    it { is_expected.not_to(include('Translation missing')) }

    context 'with the translation arguments' do
      before { record.discussable_topic_description }

      it do
        expect(I18n)
          .to(
            have_received(:t)
              .with(
                'discussion_topics.tracking_event.departed',
                city: 'Fremont',
                country_alpha2: 'US',
                model_name: Shipment.model_name.human,
                region_abbreviation: 'CA'
              )
          )
      end
    end
  end

  describe '#event' do
    let(:event_code) { 'delivered' }
    let(:record) { build(:tracking_event, event_code:) }

    it { expect(record.event).to(eq(Transponder::ORM::Event.find('delivered'))) }
    it { expect(record).to(be_valid) }

    context 'when the event code is not in Transponder' do
      let(:event_code) { 'held_at_customs' }

      it { expect(record).not_to(be_valid) }
    end
  end

  describe '#region' do
    let(:record) { build(:tracking_event) }

    it { expect(record.region).to(equal(Grid::ORM::Region.find('US-CA'))) }
  end
end
