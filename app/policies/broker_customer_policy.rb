class BrokerCustomerPolicy < ApplicationPolicy
  alias_rule :view_internal_notes?, :view_markup?, to: :broker?

  def view? = broker? || (customer? && record == companyable)

  relation_scope do |relation|
    next relation if broker?
    next relation.where(id: companyable) if customer?

    relation.none
  end
end
