require 'rails_helper'

RSpec.describe(SyncTransponderCarriersJob) do
  let(:saia_id) { '26a6a0c0-2e95-4835-ad73-4a3c8bb38cdd' }

  describe '#perform' do
    before do
      allow(Sentry).to(receive(:capture_message))
      stub_transponder_carriers({ 'data' => { 'fetchCarriers' => [{ 'id' => saia_id, 'name' => 'Old Saia', 'scac' => 'OLDS' }] } })
    end

    let!(:custom) { create(:carrier, name: 'Local Freight', scac: 'LOCL') }
    let!(:linked) { create(:carrier, transponder_id: saia_id) }

    context 'when Transponder renames the carrier' do
      before do
        stub_transponder_carriers
        described_class.perform_now
      end

      it { expect(custom.reload).to(have_attributes(name: 'Local Freight', scac: 'LOCL', transponder_id: nil)) }
      it { expect(linked.reload).to(have_attributes(name: 'Saia', scac: 'SAIA')) }
      it { expect(Sentry).not_to(have_received(:capture_message)) }
    end

    context 'when another carrier has the new name' do
      before do
        custom.update!(name: 'SAIA')
        stub_transponder_carriers
        described_class.perform_now
      end

      it { expect(linked.reload.name).to(eq('Old Saia')) }
      it { expect(Sentry).to(have_received(:capture_message).with("Carrier #{linked.id} not synced: Name has already been taken")) }
    end
  end
end
