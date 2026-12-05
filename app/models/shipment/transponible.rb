module Shipment::Transponible
  extend ActiveSupport::Concern

  included do
    def fetch_carrier_bol
      TransponderService::FetchDocument.call(self, :bol)
    end

    def fetch_carrier_pod
      TransponderService::FetchDocument.call(self, :pod)
    end

    def find_shipment = TransponderService::FindShipment.call(self)

    # @return [Boolean]
    def update_tracking_events
      return false if pro.blank?

      TransponderService::FetchTracking.call(self)
    end
  end
end
