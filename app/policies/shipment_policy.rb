class ShipmentPolicy < ApplicationPolicy
  alias_rule :view_internal_notes?, to: :broker?

  BROKER_ATTRIBUTES = %i[
                        carrier_cost
                        carrier_cost_cents
                        carrier_cost_currency
                        tracking_carrier_pro
                      ]
  CUSTOMER_ATTRIBUTES = %i[
                          bol_notes
                          created_at
                          delivered_at
                          load_id
                          picked_up_at
                          pro
                          receiver_contact_name
                          receiver_name
                          shipper_contact_name
                          shipper_name
                          updated_at
                        ]

  BROKER_ATTRIBUTES.each do |attribute|
    define_method("#{attribute}_attribute?") do
      broker?
    end
  end

  CUSTOMER_ATTRIBUTES.each do |attribute|
    define_method("#{attribute}_attribute?") do
      customer? || broker?
    end
  end

  def show?
    return false unless record

    relation.accessible_by(authorizable)
  end

  def create? = broker? || customer?
  def fetch_rates? = !carrier? && view?
  def index? = broker? || customer?
  def manage? = record.accessible_by?(authorizable)

  def view?
    return false unless record
    return record.broker_carrier&.carrier == companyable if carrier?

    manage?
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
end
