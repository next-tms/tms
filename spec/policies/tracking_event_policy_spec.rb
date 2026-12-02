require 'rails_helper'

RSpec.describe(TrackingEventPolicy) do
  let(:approved_at) { Time.current }
  let(:authorizable) { build(:broker_user) }
  let(:carrier) { create(:carrier) }
  let(:policy) { described_class.new(tracking_event, authorizable:) }
  let(:public) { false }
  let(:tracking_carrier) { nil }
  let(:tracking_event) { build(:tracking_event, approved_at:, public:, shipment: build(:shipment, tracking_carrier:)) }

  describe '#manage?' do
    subject { policy.apply(:manage?) }

    let(:authorizable) { create(:broker_user) }
    let(:tracking_event) { create(:tracking_event, :unapproved) }

    it { is_expected.to(be(false)) }

    context 'when authorizable is a root broker user' do
      let(:authorizable) { create(:root_broker_user) }

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable is a sales rep for the broker customer' do
      before do
        BrokerCustomerSalesRep.create!(broker_customer: tracking_event.shipment.broker_customer, commission_percent: 5, user: authorizable)
      end

      it { is_expected.to(be(true)) }
    end

    context 'when authorizable is a sales rep for another broker customer' do
      before { BrokerCustomerSalesRep.create!(broker_customer: create(:broker_customer), commission_percent: 5, user: authorizable) }

      it { is_expected.to(be(false)) }
    end

    context 'when authorizable.customer?' do
      let(:authorizable) { create(:customer_user, companyable: tracking_event.shipment.broker_customer) }

      it { is_expected.to(be(false)) }
    end

    context 'with the dispatch role' do
      before { authorizable.add_role(:dispatch) }

      it { is_expected.to(be(true)) }
    end
  end

  describe '#view?' do
    subject { policy.apply(:view?) }

    it { is_expected.to(be(true)) }

    context 'when not approved' do
      let(:approved_at) { nil }

      it { is_expected.to(be(true)) }

      context 'when public and authorizable.customer?' do
        let(:authorizable) { build(:customer_user) }
        let(:public) { true }

        it { is_expected.to(be(false)) }
      end

      context 'when authorizable is the tracking carrier' do
        let(:authorizable) { build(:carrier_user, companyable: carrier) }
        let(:tracking_carrier) { carrier }

        it { is_expected.to(be(false)) }
      end
    end

    context 'when not public and authorizable.carrier?' do
      let(:authorizable) { build(:carrier_user, companyable: carrier) }

      it { is_expected.to(be(false)) }

      context 'when the carrier is the tracking carrier' do
        let(:tracking_carrier) { carrier }

        it { is_expected.to(be(true)) }
      end

      context 'when another carrier is the tracking carrier' do
        let(:tracking_carrier) { create(:carrier) }

        it { is_expected.to(be(false)) }
      end
    end

    context 'when not public and authorizable.customer?' do
      let(:authorizable) { build(:customer_user) }

      it { is_expected.to(be(false)) }
    end

    context 'when public and authorizable.carrier?' do
      let(:authorizable) { build(:carrier_user) }
      let(:public) { true }

      it { is_expected.to(be(true)) }
    end

    context 'when public and authorizable.customer?' do
      let(:authorizable) { build(:customer_user) }
      let(:public) { true }

      it { is_expected.to(be(true)) }
    end
  end
end
