module TransponderService
  class FindShipment
    class << self
      # @return [Boolean]
      def call(shipment)
        raise ArgumentError, 'shipment must be a Shipment' unless shipment.is_a?(Shipment)

        pro = TransponderService.query(:find_shipment, shipment.broker_carrier, shipment).dig(:result, :tracking_number)
        return false if pro.blank?

        shipment.update!(pro:, updated_by: nil)
      end
    end
  end
end
