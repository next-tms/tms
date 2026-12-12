class ShipmentPolicy < ApplicationPolicy
  alias_rule :view_internal_notes?, to: :broker?

  include AuthorizedAttributablePolicy

  BROKER_ATTRIBUTES = %i[
    broker_notes
    carrier_cost
    carrier_cost_cents
    carrier_cost_currency
    pro
    quoted_delivery_eta_on
    tracking_carrier_pro
  ].freeze
  BROKER_METHODS = %i[total_cost].freeze
  CUSTOMER_ATTRIBUTES = %i[
    bol
    bol_notes
    created_at
    customer_reference
    delivered_at
    load_id
    picked_up_at
    receiver_contact_name
    receiver_name
    shipper_contact_name
    shipper_name
    shipper_reference
    status
    updated_at
  ].freeze
  CUSTOMER_METHODS = %i[
    accessorial_list
    average_density
    calculated_freight_class_list
    carrier_name
    customer_pro
    delivery_date
    freight_class_list
    item_description_list
    item_summaries
    loose_pieces_count
    palletized_count
    pickup_date
    receiver_state
    shipper_state
    total_charges
    total_item_weight
  ].freeze

  def create? = broker? || customer?
  def fetch_rates? = !carrier? && view?
  def index? = broker? || customer?

  def manage?
    return false if record.blank?
    return true if record.accessible_by?(authorizable)
    return broker_party? if broker?

    record_customer? && (any_role?(:root) || record.created_by == authorizable)
  end

  def party?
    return broker_party? if broker?

    record_customer? && record.created_by == authorizable
  end

  def view?
    return false unless record
    return record.broker_carrier&.carrier == companyable if carrier?

    manage? || record.accessible_by?(authorizable)
  end

  def view_carrier_references? = !customer?
  def view_charges? = broker? || customer?
  def view_costs? = broker? || carrier?

  def view_payables?
    return false unless broker? && Accounting.payables?

    authorizable.role?(:accounts_payable) || authorizable.sales_rep_for?(record.broker_customer) || authorizable.dispatcher_for?(record)
  end

  def view_shared_notes? = broker? || customer?

  relation_scope do |relation|
    next relation.where(broker_carrier: companyable.broker_carriers) if carrier?

    relation.accessible_by(authorizable)
  end

  private

  def broker_party? = any_role?(:dispatch, :root, :sales_rep_for_all_broker_customers) || record.dispatcher == authorizable
  def record_customer? = customer? && record.broker_customer == companyable
end
