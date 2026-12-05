module Mutations
  class UpdateShipment < ShipmentMutation
    argument :id, ID, required: true

    def resolve(id:, receiver: nil, shipper: nil, **arguments)
      shipment = Shipment.find_by(load_id: id)

      authorize!(shipment, to: :manage?, with: ShipmentPolicy)

      shipment.with_lock do
        assign_attributes!(shipment, shipment.applied_rate, arguments, receiver:, shipper:)
        save_shipment(shipment)
      end

      { shipment: }
    end
  end
end
