class PaymentPolicy < ApplicationPolicy
  alias_rule :index?, :show?, :view?, to: :manage?

  def manage? = broker? && Accounting.payables? && authorizable.any_role?(:accounts_payable, :root)

  relation_scope { |relation| manage? ? relation : relation.none }
end
