module Mutations
  class ShipmentMutation < BaseMutation
    include Mutations::Concerns::Shippable

    argument :bol_notes, String, required: false
    argument :customer_reference, String, required: false
    argument :delivery_hours_end_at, GraphQL::Types::ISO8601DateTime, required: false
    argument :delivery_hours_start_at, GraphQL::Types::ISO8601DateTime, required: false
    argument :pickup_hours_end_at, GraphQL::Types::ISO8601DateTime, required: false
    argument :pickup_hours_start_at, GraphQL::Types::ISO8601DateTime, required: false
    argument :pickup_on, GraphQL::Types::ISO8601Date, required: false
    argument :receiver, Types::LocationInputObject, required: false
    argument :shipper, Types::LocationInputObject, required: false
    argument :shipper_reference, String, required: false

    field :shipment, Types::ShipmentType, null: false

    HOURS = %i[delivery_hours_end_at delivery_hours_start_at pickup_hours_end_at pickup_hours_start_at].freeze
    HOURS_FORMAT = '%-l:%M %p'.freeze
    LANE_ATTRIBUTES = ['city', 'region_iso31662', 'zip_code'].freeze

    private

    def assign_attributes!(shipment, rate, arguments, receiver:, shipper:)
      shipment.assign_attributes(attributes(shipment, rate, arguments, receiver:, shipper:))
      raise_error('The lane differs from the quote', 'RATE_OUTDATED') if lane_changed?(shipment)
    end

    def attributes(shipment, rate, arguments, receiver:, shipper:)
      {
        **arguments,
        **receiver&.shipment_attributes(:receiver, shipment.receiver_address_id).to_h,
        **shipper&.shipment_attributes(:shipper, shipment.shipper_address_id).to_h,
        **arguments.slice(*HOURS).transform_values { |time| time&.strftime(HOURS_FORMAT) },
        quoted_delivery_by: quoted_delivery_by(rate, arguments[:pickup_on])
      }.compact
    end

    def lane_changed?(shipment)
      [shipment.receiver_address, shipment.shipper_address].any? do |address|
        address.present? && address.changed.intersect?(LANE_ATTRIBUTES)
      end
    end

    def quoted_delivery_by(rate, pickup_on)
      return if rate.blank? || pickup_on.blank?

      rate.transit_days.to_i.business_days.after(pickup_on)
    end

    def save_shipment(shipment, attributes = {})
      shipment.assign_attributes(attributes)
      shipment.updated_by = actor

      raise_record_errors(shipment) unless shipment.save && shipment.errors.none?
    end
  end
end
