require 'rails_helper'

RSpec.describe(DocumentableService::Shipment::Base) do
  let(:shipment) { build(:shipment) }

  describe '#check_attributes' do
    [
      DocumentableService::Shipment::BrokerBOL,
      DocumentableService::Shipment::BrokerDispatchSheet,
      DocumentableService::Shipment::BrokerEBOL,
      DocumentableService::Shipment::BrokerLabel,
      DocumentableService::Shipment::BrokerQuote
    ].each do |service|
      context "with #{service.name.demodulize}" do
        let(:check_attributes) { service.new(shipment).__send__(:check_attributes) }

        it { expect(check_attributes).to(all(satisfy { |attribute| shipment.respond_to?("saved_change_to_#{attribute}?") })) }
      end
    end
  end

  describe '#destroy_document!' do
    let(:service) { DocumentableService::Shipment::BrokerBOL.new(shipment) }
    let(:shipment) { create(:shipment) }

    before do
      allow(DocumentableService).to(receive(:call))
      shipment.broker_bol.attach(ActiveStorage::Blob.create_and_upload!(filename: 'bol.pdf', io: StringIO.new('%PDF')))
      shipment.shipper_bol = 'CHANGED'
      shipment.changes_applied
      service.__send__(:destroy_document!)
    end

    it { expect(shipment.broker_bol).not_to(be_attached) }
    it { expect(shipment.saved_change_to_shipper_bol?).to(be(true)) }
  end
end
