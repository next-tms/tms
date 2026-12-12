class AddQuotedDeliveryEtaOnToShipments < ActiveRecord::Migration[8.1]
  class Address < ActiveRecord::Base
    def time_zone = ActiveSupport::TimeZone.new(time_zone_name.presence || 'America/Los_Angeles')
  end

  class Rate < ActiveRecord::Base; end

  class Shipment < ActiveRecord::Base
    self.record_timestamps = false

    belongs_to :applied_rate, class_name: 'AddQuotedDeliveryEtaOnToShipments::Rate'
    belongs_to :shipper_address, class_name: 'AddQuotedDeliveryEtaOnToShipments::Address'
  end

  def up
    add_column(:shipments, :quoted_delivery_eta_on, :date)

    Shipment.reset_column_information

    say('populate(:shipments, :quoted_delivery_eta_on)')

    Shipment
      .joins(:applied_rate)
      .includes(:applied_rate, :shipper_address)
      .where.not(picked_up_at: nil)
      .where.not(rates: { transit_days: nil })
      .find_each do |shipment|
        picked_up_on = shipment.picked_up_at.in_time_zone(shipment.shipper_address.time_zone).to_date

        shipment.update!(quoted_delivery_eta_on: shipment.applied_rate.transit_days.business_days.after(picked_up_on))
      end
  end

  def down
    remove_column(:shipments, :quoted_delivery_eta_on)
  end
end
