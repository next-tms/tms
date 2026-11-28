class BrokerCarrierPolicy < ApplicationPolicy
  alias_rule :view_internal_notes?, :view_markup?, to: :broker?

  def view? = broker? || (carrier? && record.carrier == companyable)

  relation_scope do |relation|
    next relation if broker?
    next relation.where(carrier: companyable) if carrier?

    relation.none
  end
end
