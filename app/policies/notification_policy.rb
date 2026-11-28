class NotificationPolicy < ApplicationPolicy
  alias_rule :view?, to: :manage?

  def manage? = record.recipient == authorizable

  relation_scope { |relation| relation.where(recipient: authorizable) }
end
