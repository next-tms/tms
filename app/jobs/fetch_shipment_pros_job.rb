class FetchShipmentProsJob < ApplicationJob
  def perform
    searchable_broker_carriers, broker_carriers = BrokerCarrier.api_configured.partition(&:automatically_find_shipment?)
    confirmed_shipments = Shipment.where(broker_carrier: broker_carriers).where.not(pickup_confirmation: [nil, ''])
    searchable_shipments = Shipment.where(broker_carrier: searchable_broker_carriers, pro: [nil, ''])
    shipments = confirmed_shipments
                .pending_pickup
                .or(confirmed_shipments.pending_delivery.where(pro: [nil, '']))
                .or(searchable_shipments.pending_pickup)
                .or(searchable_shipments.pending_delivery)

    shipments.find_each { |shipment| FetchShipmentProJob.perform_later(shipment) }
  end
end
