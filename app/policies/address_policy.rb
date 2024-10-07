class AddressPolicy < ApplicationPolicy
  include AuthorizedAttributablePolicy

  BROKER_ATTRIBUTES = %i[].freeze
  CUSTOMER_ATTRIBUTES = %i[city country_alpha2 name region_iso31662 street street2 zip_code].freeze
end
