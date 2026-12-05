module Mutations
  class CreateShipment < ShipmentMutation
    include Mutations::Concerns::Rateable

    argument :rate_id, ID, required: true

    def resolve(rate_id:, receiver: nil, shipper: nil, **arguments)
      rate = Rate.find_by(id: rate_id)
      shipment = rate&.shipment

      authorize!(shipment, to: :fetch_rates?, with: ShipmentPolicy)

      shipment.with_lock do
        check_bookable!(shipment, rate)
        save_shipment(shipment, applied_rate_uid: rate.uid, booked_at: Time.current, quote_only: false)
        assign_attributes!(shipment, rate, arguments, receiver:, shipper:)
        save_shipment(shipment)
      end

      { shipment: }
    end

    private

    def bookable?(rate) = quotable?(rate) && (rate.expires_at.blank? || rate.expires_at.future?)

    def check_bookable!(shipment, rate)
      raise_error('Customer not found', 'NOT_FOUND') if shipment.broker_customer.blank?
      raise_error('Shipment is already booked', 'BOOKED') if shipment.booked_at.present?
      raise_error('Rate is not bookable', 'UNBOOKABLE_RATE') unless bookable?(rate) && eligible?(shipment, rate)
    end

    def eligible?(shipment, rate)
      return true if user_type == :broker

      shipment.valid_broker_carriers_for_quotation(user_type).exists?(id: rate.broker_carrier_id)
    end
  end
end
