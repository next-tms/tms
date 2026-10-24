class UpchargeRule < ApplicationRecord
  audited

  belongs_to :broker_customer
  belongs_to :packaging

  monetize :upcharge_cents
  validates :min, presence: true
end
