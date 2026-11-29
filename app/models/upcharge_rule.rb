class UpchargeRule < ApplicationRecord
  audited

  belongs_to :broker_customer

  belongs_to_orm :packaging, class_name: 'Transponder::ORM::Packaging', foreign_key: :packaging_code

  monetize :upcharge_cents
  validates :min, presence: true
end
