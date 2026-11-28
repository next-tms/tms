class CustomerPolicy < ApplicationPolicy
  def view? = broker? || (customer? && record == companyable.customer)

  relation_scope do |relation|
    next relation if broker?
    next relation.where(id: companyable.customer_id) if customer?

    relation.none
  end
end
