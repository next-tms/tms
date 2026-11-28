class FetchShipmentProJob < ApplicationJob
  def perform(shipment)
    shipment.fetch_pro
    Shipment::TrackJob.perform_later(shipment) if shipment.pro.present?
  end
end
