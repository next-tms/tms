require 'rails_helper'

RSpec.describe(DocumentableService::Shipment::CreateBrokerQuoteJob) do
  describe '.queue_name' do
    it { expect(described_class.queue_name).to(eq('high_priority')) }
  end
end
