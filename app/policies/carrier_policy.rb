class CarrierPolicy < ApplicationPolicy
  def view? = broker? || (carrier? && record == companyable)

  relation_scope do |relation|
    next relation if broker?
    next relation.where(id: companyable) if carrier?

    relation.none
  end
end
