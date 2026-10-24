class ReportPolicy < ApplicationPolicy
  def index? = broker? && any_role?(:accounts_receivable, :dispatch, :sales_rep)
  def manage? = !record.preset? && view? && (admin? || record.created_by == authorizable)
  def view? = index?
end
