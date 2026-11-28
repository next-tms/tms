module AuthorizedAttributablePolicy
  BROKER_METHODS = [].freeze
  CUSTOMER_METHODS = [].freeze

  def view_attribute?(attribute)
    attribute = attribute.to_sym
    return broker? || customer? if (self.class::CUSTOMER_ATTRIBUTES + self.class::CUSTOMER_METHODS).include?(attribute)

    broker? && (self.class::BROKER_ATTRIBUTES + self.class::BROKER_METHODS).include?(attribute)
  end
end
