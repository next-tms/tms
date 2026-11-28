class RatePolicy < ApplicationPolicy
  alias_rule :view_costs?, to: :broker?

  def view_charges? = broker? || customer?
end
