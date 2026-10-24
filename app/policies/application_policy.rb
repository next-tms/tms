class ApplicationPolicy
  include ActionPolicy::Policy::Core
  include ActionPolicy::Policy::Authorization
  include ActionPolicy::Policy::PreCheck
  include ActionPolicy::Policy::Reasons
  include ActionPolicy::Policy::Aliases
  include ActionPolicy::Policy::Scoping
  include ActionPolicy::Policy::Cache
  include ActionPolicy::Policy::CachedApply

  extend ActionPolicy::ScopeMatchers::ActionControllerParams
  extend ActionPolicy::ScopeMatchers::ActiveRecord

  prepend ActionPolicy::Policy::Rails::Instrumentation

  alias_rule :create?, :destroy?, :edit?, :new?, :update?, to: :manage?
  alias_rule :show?, to: :view?

  authorize :authorizable

  default_rule :manage?

  delegate :broker?, :carrier?, :customer?, to: :authorizable

  scope_matcher :action_controller_params, ActionController::Parameters
  scope_matcher :active_record_relation, ActiveRecord::Relation

  def admin?
    return false unless any_role?(:root)
    return true if broker?

    record.try(companyable.model_name.singular.to_sym) == companyable
  end

  def any_role?(*roles) = authorizable.any_role?(*roles)
  def index? = false
  def manage? = admin? || owner? || party?
  def owner? = companyable_owner? || record.try(:created_by) == authorizable || record.try(:user) == authorizable

  def party?
    owner? || authorizable.roles.any? do |role|
      record.try(role) == authorizable || record.try(role.to_s.pluralize.to_sym)&.include?(authorizable)
    end
  end

  def view? = party?

  private

  def companyable = authorizable.companyable

  def companyable_owner?
    return false if broker?

    record == companyable || record.try(companyable.model_name.singular.to_sym) == companyable
  end
end
