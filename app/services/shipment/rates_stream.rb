class Shipment::RatesStream
  class << self
    def pending_key(shipment, shipment_fingerprint, declared_freight_classes)
      [:rates_pending, shipment.id, shipment_fingerprint, declared_freight_classes]
    end
  end

  attr_reader :shipment, :user_type

  def initialize(shipment, user_type)
    @shipment = shipment
    @user_type = user_type
  end

  def broadcast = RatesChannel.broadcast_stream_to(*streamables, content: turbo_streams)
  def streamables = [shipment, :rates, user_type]
  def turbo_streams = [*declared_freight_classes.map { |declared| update_rates(declared) }, (remove_loading unless pending?)].compact.join

  private

  def declared_freight_classes
    Shipment::FetchAndCreateRatesService.new(shipment, shipment_fingerprint: shipment.fingerprint, user_type:).declared_freight_classes
  end

  def helpers = ApplicationController.helpers

  def pending?
    declared_freight_classes.any? { |declared| Rails.cache.exist?(self.class.pending_key(shipment, shipment.fingerprint, declared)) }
  end

  def rates(declared_freight_classes)
    shipment
      .rates
      .where(
        broker_carrier: shipment.valid_broker_carriers_for_quotation(user_type),
        declared_freight_classes:,
        shipment_fingerprint: shipment.fingerprint
      )
      .sort_by { |rate| [rate.errored? ? 1 : 0, rate.cost_cents] }
  end

  def remove_loading = helpers.turbo_stream_action_tag(:remove, target: 'rates_loading')

  def update_rates(declared_freight_classes)
    template = ApplicationController.render(
      partial: 'rates_service/rates',
      locals: { rates: rates(declared_freight_classes), shipment:, user_type: }
    )

    helpers.turbo_stream_action_tag(:update, target: "rates_#{declared_freight_classes}", template:)
  end
end
