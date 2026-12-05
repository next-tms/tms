class FindShipmentJob < ApplicationJob
  def perform(shipment)
    shipment.find_shipment
    Shipment::TrackJob.perform_later(shipment) if shipment.pro.present?
  end
end
