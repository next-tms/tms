class ReceivablePolicy < ApplicationPolicy
  include AuthorizedAttributablePolicy

  BROKER_ATTRIBUTES = %i[authorized_at invoiced sent_at].freeze
  CUSTOMER_ATTRIBUTES = %i[balance balance_cents due_by paid_at total total_cents].freeze

  def index? = accounts_receivable? || (customer? && authorizable.role?(:accounts_payable))

  def view?
    return false unless record
    return true if accounts_receivable?

    customer? && record.shipment.broker_customer == companyable
  end

  relation_scope do |relation|
    next relation if accounts_receivable?
    next relation.where(shipment: Shipment.where(broker_customer: companyable)) if customer?

    relation.none
  end

  private

  def accounts_receivable? = broker? && authorizable.any_role?(:accounts_receivable, :root)
end
