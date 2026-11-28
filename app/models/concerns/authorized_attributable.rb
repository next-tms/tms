module AuthorizedAttributable
  class UnauthorizedAttributeError < StandardError; end

  extend ActiveSupport::Concern

  class_methods do
    def authorized_attributable? = true

    def authorized_attributes(authorizable = nil)
      return [] if authorizable.blank?

      return broker_attributes if authorizable.broker?
      return customer_attributes if authorizable.customer?

      []
    end

    def exportable_attributes(authorizable = nil)
      return [] if authorizable.blank?

      return broker_attributes + broker_methods if authorizable.broker?
      return customer_attributes + customer_methods if authorizable.customer?

      []
    end

    def exportable_preloads(attributes) = attributes.filter_map { |attribute| method_preloads[attribute.to_sym] }
    def method_preloads = {}
    def policy_class = "#{name}Policy".constantize

    private

    def broker_attributes = customer_attributes + policy_class::BROKER_ATTRIBUTES.map(&:to_s)
    def broker_methods = customer_methods + policy_class::BROKER_METHODS.map(&:to_s)
    def customer_attributes = policy_class::CUSTOMER_ATTRIBUTES.map(&:to_s)
    def customer_methods = policy_class::CUSTOMER_METHODS.map(&:to_s)
  end

  def authorized_attribute!(attribute, authorizable)
    return public_send(attribute) if authorized_attribute?(attribute, authorizable)

    raise UnauthorizedAttributeError, "Unauthorized access to ##{attribute}"
  end

  def authorized_attribute?(attribute, authorizable) = policy(authorizable).view_attribute?(attribute)
  def authorized_attributable? = true
  def authorized_attributes?(*attributes, authorizable) = attributes.all? { |attribute| authorized_attribute?(attribute, authorizable) }
  def policy(authorizable) = self.class.policy_class.new(self, authorizable:)
end
