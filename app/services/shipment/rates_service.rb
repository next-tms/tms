class Shipment::RatesService
  class << self
    def call(*, **)
      SERVICE_CLASSES.map { |service_class| service_class.new(*, **).call }.flatten
    end

    def pool = POOL.value
  end

  POOL = Concurrent::Delay.new { Concurrent::FixedThreadPool.new(Concurrency.rate_threads) }
  SERVICE_CLASSES = [FromPricingRules, FromTransponderService].freeze
end
