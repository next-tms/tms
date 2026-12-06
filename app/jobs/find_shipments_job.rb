class FindShipmentsJob < ApplicationJob
  def perform
    scope = Shipment.where(broker_carrier: BrokerCarrier.api_configured.select(&:find_shipment_implemented?), pro: [nil, ''])
    scope.pending_pickup.or(scope.pending_delivery).find_each { |shipment| FindShipmentJob.perform_later(shipment) }
  end
end
