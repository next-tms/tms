class PaymentTransactionPolicy < ApplicationPolicy
  alias_rule :index?, to: :payables?

  def payables? = accounts_payable? && Accounting.payables?

  def manage?
    return payables? unless carrier?

    Accounting.payables? && (record.broker_carrier.nil? || record.broker_carrier.carrier == companyable)
  end

  def view?
    return false unless record
    return true if payables?

    carrier? && record.broker_carrier&.carrier == companyable
  end

  relation_scope do |relation|
    next relation if accounts_payable?
    next relation.where(broker_carrier: companyable.broker_carriers) if carrier?

    relation.none
  end

  private

  def accounts_payable? = broker? && authorizable.any_role?(:accounts_payable, :root)
end
