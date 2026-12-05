class Shipment::CreateRatesJob < ApplicationJob
  class << self
    def pool = POOL.value
  end

  queue_as :high_priority

  def perform(shipment, shipment_fingerprint, user_type, declared_freight_classes, broker_carrier_ids = [])
    raise ArgumentError, 'declared_freight_classes must be one of true, false' if [true, false].exclude?(declared_freight_classes)

    raise ArgumentError, 'shipment must be a Shipment' unless shipment.is_a?(Shipment)
    raise ArgumentError, 'shipment_fingerprint must be a String' unless shipment_fingerprint.is_a?(String)
    raise ArgumentError, 'user_type must be one of :broker, :customer' if %i[broker customer].exclude?(user_type)

    return if shipment.reload.fingerprint != shipment_fingerprint

    broker_carriers = if broker_carrier_ids.any?
                        BrokerCarrier.where(id: broker_carrier_ids)
                      else
                        shipment.valid_broker_carriers_for_quotation(user_type)
                      end

    rates_stream = Shipment::RatesStream.new(shipment, user_type)

    futures = broker_carriers.map do |broker_carrier|
      Concurrent::Promises.future_on(self.class.pool) do
        Rails.application.executor.wrap do
          Shipment::RatesService.call(broker_carrier, shipment, declared_freight_classes:, save: true)
          rates_stream.broadcast
        end
      end
    end

    futures.each(&:value!)

    Rails.cache.delete(Shipment::RatesStream.pending_key(shipment, shipment_fingerprint, declared_freight_classes))
    rates_stream.broadcast
  end

  POOL = Concurrent::Delay.new { Concurrent::FixedThreadPool.new(Concurrency.rate_threads) }
end
