require 'rails_helper'

RSpec.describe(Concurrency) do
  before { stub_const('ENV', ENV.to_h.merge('JOB_CONCURRENCY' => '3', 'RAILS_MAX_THREADS' => '5')) }

  describe '.db_pool' do
    it { expect(described_class.db_pool).to(eq(15)) }
  end

  describe '.rate_threads' do
    it { expect(described_class.rate_threads).to(eq(8)) }
  end
end
