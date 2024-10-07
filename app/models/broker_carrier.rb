class BrokerCarrier < ApplicationRecord
  class << self
    def companyable_order
      joins(:carrier).order('carriers.name')
    end

    def ransackable_associations(auth_object = nil) = [ 'broker_customer', 'carrier' ]
    def ransackable_broker_attributes(auth_object = nil) = [ 'name', 'shipments_count' ]
    def ransackable_customer_attributes(auth_object = nil) = [ 'name', 'shipments_count' ]
  end

  include AccountingSyncable
  include AuthorizedAttributable
  include Companyable

  accounting_syncs :vendor, match: -> { { name: carrier.name } }

  audited

  delegate :acts_as_broker?, :pickup_number_is_tracking_number?, :scac, to: :carrier

  encrypts :encrypted_ach_account_number
  encrypts :encrypted_ach_bank_name
  encrypts :encrypted_ach_routing_number
  encrypts :encrypted_api_key

  belongs_to :broker_customer, optional: true
  belongs_to :carrier
  belongs_to :check_mailing_address, class_name: 'Address', optional: true

  has_many :overlength_rules
  has_many :payment_transactions
  has_many :payments
  has_many :preferred_by_broker_customers, class_name: 'PreferredBrokerCarrier'
  has_many :pricing_rules
  has_many :rates
  has_many :shipments

  has_many :pickups, through: :rates
  has_many :terminals, through: :carrier

  monetize :quote_padding_cents

  normalizes :encrypted_ach_account_number, :encrypted_ach_bank_name, :encrypted_ach_routing_number, with: ->(value) { value.squish }

  scope :api_configured, -> { where(id: joins(:carrier).merge(Carrier.with_api).select(&:api_configured?).map(&:id)) }
  scope :api_unconfigured, -> { where.not(id: api_configured.ids) }
  scope :blanket, -> { where(broker_customer: nil) }

  validates :encrypted_ach_routing_number, allow_blank: true, format: { with: /\A\d{9}\z/ }

  accepts_nested_attributes_for :check_mailing_address
  accepts_nested_attributes_for :overlength_rules, allow_destroy: true
  accepts_nested_attributes_for :pricing_rules, allow_destroy: true

  def ach? = encrypted_ach_account_number.present? && encrypted_ach_routing_number.present?
  def api_configured? = carrier.required_credential_types.any? && credential_columns.all? { |column| public_send(column).present? }
  def bol_requires_tracking_number? = !ignore_bol_requires_tracking_number && !!carrier.bol_requires_tracking_number?
  def broker_customer_specific_name = broker_customer.blank? ? carrier.name : "#{carrier.name} - #{broker_customer.customer.name}"
  alias name broker_customer_specific_name

  def api_configured?
    carrier.broker_carrier_credential_columns.any? &&
    carrier.broker_carrier_credential_columns.map { |column| public_send(column) }.all?(&:present?)
  end

  def payable_check_mailing_address = check_mailing_address || imported_check_mailing_address

  def to_accounting_vendor
    Accounting::Vendor.new(
      billing_address: payable_check_mailing_address&.to_accounting_address,
      company_name: carrier.legal_name.presence || carrier.name,
      display_name: carrier.name
    )
  end
end
