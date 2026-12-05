module TransponderService
  module Input
    class FindShipment < Base
      def build = { delivered_on:, destination:, origin:, pickup_on:, references:, weight: }

      private

      def delivered_on = object.delivered_at&.to_date&.iso8601
      def destination = Location.call(object.receiver_address, contactable: nil)
      def origin = Location.call(object.shipper_address, contactable: nil)
      def pickup_on = (object.picked_up_at&.to_date || object.pickup_on)&.iso8601

      def references
        {
          bol_number: [object.bol, object.shipper_bol],
          order_number: [object.shipper_reference],
          pickup_number: [object.pickup_confirmation],
          po_number: [object.customer_reference],
          unlabeled: [object.load_id.to_s]
        }.transform_values(&:compact_blank).compact_blank
      end

      def weight
        total_weight = object.total_weight
        { amount: total_weight, unit: 'lb' } if total_weight.positive?
      end
    end
  end
end
