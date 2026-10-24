class ContactPolicy < ApplicationPolicy
  alias_rule :index?, to: :broker?

  include AuthorizedAttributablePolicy

  BROKER_ATTRIBUTES = %i[comments email first_name job_title label last_name mobile_phone work_phone].freeze
  CUSTOMER_ATTRIBUTES = [].freeze
end
