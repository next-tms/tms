require 'rails_helper'

RSpec.describe(TrackingEvent) do
  it_behaves_like 'discussable_topic'

  describe '.approved' do
    subject { described_class.approved }

    let!(:approved_tracking_event) { create(:tracking_event) }

    before { create(:tracking_event, :unapproved) }

    it { is_expected.to(contain_exactly(approved_tracking_event)) }
  end

  describe '.unapproved' do
    subject { described_class.unapproved }

    let!(:unapproved_tracking_event) { create(:tracking_event, :unapproved) }

    before { create(:tracking_event) }

    it { is_expected.to(contain_exactly(unapproved_tracking_event)) }
  end

  describe '.visible' do
    subject { described_class.visible }

    let!(:visible_tracking_event) { create(:tracking_event) }

    before do
      create(:tracking_event, :unapproved)
      create(:tracking_event, public: false)
    end

    it { is_expected.to(contain_exactly(visible_tracking_event)) }
  end

  describe '#apply_to_shipment' do
    let(:at) { 1.hour.ago.round }
    let(:event_code) { 'picked_up' }
    let(:record) { build(:tracking_event, at:, event_code:, shipment:) }
    let(:shipment) { build(:shipment, picked_up_at: nil) }

    before { record.apply_to_shipment }

    it { expect(shipment.picked_up_at).to(eq(at)) }

    context 'when the shipment already has the milestone' do
      let(:shipment) { build(:shipment, picked_up_at: 1.day.ago.round) }

      it { expect(shipment.picked_up_at).not_to(eq(at)) }
    end

    context 'when the event code is not a milestone' do
      let(:event_code) { 'departed' }

      it { expect(shipment.changes).not_to(include('picked_up_at')) }
    end
  end

  describe '#approve' do
    subject { record.approve(approved_by) }

    let(:approved_by) { create(:broker_user) }
    let(:record) { create(:tracking_event, :unapproved, event_code: 'delivered', shipment:) }
    let(:shipment) { create(:shipment, delivered_at: nil) }

    it { is_expected.to(be(true)) }

    context 'when approved' do
      before { record.approve(approved_by) }

      it { expect(record.reload).to(be_approved) }
      it { expect(record.reload.approved_by).to(eq(approved_by)) }
      it { expect(shipment.reload.delivered_at).to(be_present) }
      it { expect(shipment.reload.updated_by).to(eq(approved_by)) }
    end

    context 'when the shipment is invalid' do
      before { allow(shipment).to(receive(:save).and_return(false)) }

      it { is_expected.to(be_nil) }

      context 'when approved' do
        before { record.approve(approved_by) }

        it { expect(record.reload).not_to(be_approved) }
      end
    end
  end

  describe '#approved?' do
    subject { build(:tracking_event, approved_at:) }

    let(:approved_at) { Time.current }

    it { is_expected.to(be_approved) }

    context 'when approved_at is blank' do
      let(:approved_at) { nil }

      it { is_expected.not_to(be_approved) }
    end
  end

  describe '#approvers' do
    subject { record.approvers }

    let!(:dispatcher) { create(:broker_user).tap { |user| user.add_role(:dispatch) } }
    let(:record) { build(:tracking_event, :unapproved, shipment:) }
    let(:shipment) { create(:shipment, updated_by: nil) }
    let(:unsubscribed_dispatcher) { create(:broker_user).tap { |user| user.add_role(:dispatch) } }

    before { shipment.discussion.subscriptions.create!(canceled_at: Time.current, contact: unsubscribed_dispatcher.contact) }

    it { is_expected.to(include(dispatcher)) }
    it { is_expected.not_to(include(unsubscribed_dispatcher)) }
  end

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
    subject { build(:tracking_event).contact_scope }

    it { is_expected.to(eq(:broker)) }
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

  describe '#visible?' do
    subject { build(:tracking_event, approved_at:, public:) }

    let(:approved_at) { Time.current }
    let(:public) { true }

    it { is_expected.to(be_visible) }

    context 'when not approved' do
      let(:approved_at) { nil }

      it { is_expected.not_to(be_visible) }
    end

    context 'when not public' do
      let(:public) { false }

      it { is_expected.not_to(be_visible) }
    end
  end

  describe 'callbacks' do
    let!(:dispatcher) { create(:broker_user).tap { |user| user.add_role(:dispatch) } }
    let(:shipment) { create(:shipment, updated_by: nil) }

    before { create(:tracking_event, shipment:) }

    it { expect(TrackingEventNotifier.count).to(eq(0)) }

    context 'when unapproved' do
      before { create(:tracking_event, :unapproved, shipment:) }

      it { expect(TrackingEventNotifier.count).to(eq(1)) }
      it { expect(Noticed::Notification.where(event: TrackingEventNotifier.all, recipient: dispatcher).count).to(eq(1)) }
    end
  end
end
