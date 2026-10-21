class ShipmentAccessorial < ApplicationRecord
  attr_accessor :suggested

  after_initialize :calculate_default_charge, if: -> { new_record? && accessorial && charge.nil? }

  before_validation :calculate_default_charge, if: :accessorial, on: :create

  belongs_to :accessorial
  belongs_to :shipment

  monetize :cost_cents, allow_nil: true
  monetize :charge_cents, allow_nil: true

  def accessorial_key = accessorial&.key

  def accessorial_key=(key)
    self.accessorial = Integer(key, exception: false)&.then { |id| Accessorial.find(id) } || Accessorial.with_transponder_codes(key).first
  end

  private

  def calculate_default_charge
    self.cost = Money.new(0, accessorial.upcharge_currency) if cost.blank? || cost.zero?
    charge = cost
    if accessorial.upcharge_percent.present? && accessorial.upcharge_percent.positive?
      charge += (cost * (0.01 * accessorial.upcharge_percent))
    end
    charge += accessorial.upcharge if accessorial.upcharge.present? && accessorial.upcharge.positive?
    self.charge = charge
  end
end
