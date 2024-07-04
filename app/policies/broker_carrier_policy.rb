class BrokerCarrierPolicy < ApplicationPolicy
  alias_rule :view_internal_notes?, :view_markup?, to: :broker?

  BROKER_ATTRIBUTES = %i[
                        account
                        account_desc
                        accounting_notes
                        accounting_vendor_id
                        create_invoice_on_pickup
                        days_to_pay_after_invoice_date
                        default_bol_notes
                        ignore_bol_requires_tracking_number
                        quote_padding_cents
                        quote_padding_currency
                        shipments_count
                      ]
  CUSTOMER_ATTRIBUTES = %i[name]

  include AuthorizedAttributablePolicy

  def manage?
    return false unless broker?

    admin? || any_role?(:accounts_payable, :carrier_relations)
  end

  def view? = broker? || (carrier? && record.carrier == companyable)

  relation_scope do |relation|
    next relation if broker?
    next relation.where(carrier: companyable) if carrier?

    relation.none
  end
end
