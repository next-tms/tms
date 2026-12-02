class TrackingEventPolicy < ApplicationPolicy
  delegate :shipment, to: :record

  def manage? = broker? && (admin? || dispatcher_or_sales_rep?)
  def view? = broker? || (record.approved? && (record.public? || tracking_carrier?))

  private

  def dispatcher_or_sales_rep? = authorizable.dispatcher_for?(shipment) || authorizable.sales_rep_for?(shipment&.broker_customer)
  def tracking_carrier? = carrier? && shipment&.tracking_carrier_id == companyable.id
end
