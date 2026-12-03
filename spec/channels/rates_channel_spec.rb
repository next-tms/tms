require 'rails_helper'

RSpec.describe(RatesChannel) do
  let(:rates_stream) { instance_double(Shipment::RatesStream, turbo_streams: '<turbo-stream></turbo-stream>') }
  let(:shipment) { create(:shipment) }
  let(:signed_stream_name) { described_class.signed_stream_name([shipment, :rates, :broker]) }

  before do
    allow(Shipment::RatesStream).to(receive(:new).and_return(rates_stream))
    stub_connection(current_user: create(:broker_user))
  end

  context 'with a signed stream name' do
    before { subscribe(signed_stream_name:) }

    it { expect(Shipment::RatesStream).to(have_received(:new).with(shipment, :broker)) }
    it { expect(subscription).to(be_confirmed) }
    it { expect(subscription).to(have_stream_from(Turbo.signed_stream_verifier.verified(signed_stream_name))) }
    it { expect(transmissions.last).to(eq('<turbo-stream></turbo-stream>')) }
  end

  context 'with a tampered stream name' do
    before { subscribe(signed_stream_name: 'tampered') }

    it { expect(subscription).to(be_rejected) }
  end
end
