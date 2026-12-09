require 'rails_helper'

RSpec.describe(Shipment::RatesService) do
  describe '.pool' do
    it { expect(described_class.pool).to(be_a(Concurrent::FixedThreadPool)) }
    it { expect(described_class.pool.max_length).to(eq(Concurrency.rate_threads)) }
  end
end
