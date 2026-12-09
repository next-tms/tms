require 'rails_helper'

RSpec.describe(DispatchShipmentPickupJob) do
  let(:pickup) { create(:pickup) }
  let(:success) { true }

  before do
    allow(PickupNotifier).to(receive(:with).and_call_original)
    allow(TransponderService::CreatePickup).to(receive(:call).and_return(success))
  end

  describe '#perform' do
    before { described_class.perform_now(pickup) }

    it { expect(TransponderService::CreatePickup).to(have_received(:call).with(pickup)) }
    it { expect(PickupNotifier).to(have_received(:with).with(pickup:, pickup_action_type: :pickup_service_dispatched)) }

    context 'when the pickup is not created' do
      let(:success) { false }

      it { expect(PickupNotifier).not_to(have_received(:with)) }
    end
  end
end
