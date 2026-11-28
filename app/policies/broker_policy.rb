class BrokerPolicy < ApplicationPolicy
  alias_rule :show?, to: :broker?

  relation_scope { |relation| broker? ? relation : relation.none }
end
