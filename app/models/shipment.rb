class Shipment < ApplicationRecord
  class << self
    def address_name_sql(role) = Arel.sql("(SELECT addresses.name FROM addresses WHERE addresses.id = #{table_name}.#{role}_address_id)")
    def customer_authorizable?(auth_object) = auth_object.is_a?(User) && auth_object.customer?
    def last_load_id = maximum(:load_id) || Setting.first_load_id.to_i
    def lock_load_ids = connection.execute("SELECT pg_advisory_xact_lock(hashtext('shipments.load_id'))")
    def ransack_aliases(auth_object = nil) = customer_authorizable?(auth_object) ? CUSTOMER_REFERENCE_ALIASES : {}

    def ransackable_associations(auth_object = nil)
      associations = RANSACKABLE_ASSOCIATIONS - private_associations(auth_object)
      return associations unless broker_authorizable?(auth_object)

      (associations + ['tracking_carrier']).sort
    end

    def ransackable_attributes(auth_object = nil) = super - (customer_authorizable?(auth_object) ? CUSTOMER_HIDDEN_COLUMNS : [])
    def ransackable_scopes(auth_object = nil) = broker_authorizable?(auth_object) ? RANSACKABLE_SCOPES : []
    def ransackable_scopes_skip_sanitize_args = ['broker_customers_of', 'dispatched_by']
  end

  include AuthorizedAttributable
  include Discussable
  include Documentable
  include Problematic

  include Shipment::Exportable
  include Shipment::Fingerprintable
  include Shipment::HasPaymentTransactions
  include Shipment::HasReceivables
  include Shipment::Transponible

  CUSTOMER_HIDDEN_COLUMNS = [
    'pickup_confirmation',
    'pro',
    'quoted_delivery_eta_on',
    'tracking_carrier_pickup_confirmation',
    'tracking_carrier_pro'
  ].freeze
  CUSTOMER_REFERENCE_ALIASES = { 'pro' => 'customer_pro', 'tracking_carrier_pro' => 'customer_pro' }.freeze
  DOCUMENTABLE_TYPES = %i[broker_bol broker_ebol broker_label broker_dispatch_sheet broker_quote].freeze
  RANSACKABLE_ASSOCIATIONS = ['broker_carrier', 'broker_customer', 'receiver_address', 'shipper_address'].freeze
  RANSACKABLE_SCOPES = [
    'active',
    'booked',
    'broker_customers_of',
    'delivered',
    'dispatched_by',
    'missing_delivery_appointment',
    'missing_pricing',
    'missing_pro',
    'pending_delivery',
    'pending_departure',
    'pending_dispatch',
    'pending_found',
    'pending_pickup',
    'pending_quotation',
    'pending_quotation_or_canceled_recently'
  ].freeze
  REFERENCE_ATTRIBUTES = %i[bol customer_reference pickup_confirmation pro quote_id shipper_reference].freeze
  SEARCH_ATTRIBUTES = [
    'bol_notes',
    'broker_carrier_carrier_name',
    'broker_carrier_carrier_scac',
    'broker_customer_customer_name',
    'broker_notes',
    'load_id_text',
    'pro',
    'receiver_address_city',
    'receiver_address_name',
    'receiver_address_zip_code',
    'receiver_contact_name',
    'shipper_address_city',
    'shipper_address_name',
    'shipper_address_zip_code',
    'shipper_contact_name',
    'tracking_carrier_pro'
  ].freeze
  SEARCH_PREDICATE = :"#{SEARCH_ATTRIBUTES.join('_or_')}_i_cont"

  attr_accessor :dispatch_pickup

  audited

  belongs_to :broker_carrier, counter_cache: true, optional: true

  belongs_to :dispatcher, class_name: 'User'

  has_associated_audits

  has_many :claims, dependent: :restrict_with_error
  has_many :commissions, dependent: :destroy

  has_many :tracking_events, dependent: :destroy
  accepts_nested_attributes_for :tracking_events, allow_destroy: true, reject_if: :all_blank

  has_many :payment_transactions, dependent: :restrict_with_error
  has_many :payments, through: :payment_transactions

  has_many :pickups, dependent: :destroy

  belongs_to :created_by, class_name: 'User', optional: true
  belongs_to :updated_by, class_name: 'User', optional: true

  has_many :items, dependent: :destroy
  accepts_nested_attributes_for :items, allow_destroy: true, reject_if: :all_blank

  belongs_to :applied_rate, class_name: 'Rate', optional: true
  has_many :rates, dependent: :destroy

  has_many :shipment_accessorials, dependent: :destroy
  accepts_nested_attributes_for :shipment_accessorials, allow_destroy: true, reject_if: :all_blank
  has_many :accessorials, through: :shipment_accessorials

  has_one_attached :broker_bol
  has_one_attached :broker_ebol
  has_one_attached :broker_dispatch_sheet
  has_one_attached :broker_label
  has_one_attached :broker_quote
  has_one_attached :carrier_bol   # TODO: Rename to carrier_scanned_bol
  has_one_attached :carrier_label # TODO: Rename to carrier_bol
  has_one_attached :carrier_pod
  has_one_attached :broker_carrier_quote

  has_many :document_attachments,
           -> { where(name: Shipment.attachment_reflections.keys) },
           as: :record,
           class_name: 'ActiveStorage::Attachment',
           dependent: nil,
           inverse_of: :record

  belongs_to :receiver_address, class_name: 'Address'
  belongs_to :shipper_address, class_name: 'Address'

  delegate :name, to: :receiver_address, prefix: true, allow_nil: true
  delegate :name, to: :shipper_address, prefix: true, allow_nil: true

  belongs_to :tracking_carrier, class_name: 'Carrier', optional: true

  belongs_to :broker_customer, optional: true

  after_create :notify_of_new_shipment

  before_save :remove_tracking_events, if: -> { pro_changed? || tracking_carrier_pro_changed? }
  before_save :recalculate_accessorials, if: :broker_customer_id_changed?
  before_save :maybe_sync_broker_carrier_pickup_confirmation_and_pro
  before_save :maybe_sync_tracking_carrier_pickup_confirmation_and_tracking_carrier_pro
  # Remove tracking_carrier_* information when changed from broker to carrier
  before_save :maybe_remove_tracking_carrier, if: :broker_carrier_id_changed?
  before_save :maybe_remove_tracking_carrier_pickup_confirmation, if: :broker_carrier_id_changed?
  before_save :maybe_remove_tracking_carrier_pro, if: :broker_carrier_id_changed?
  # Reference sanitization

  # Fill in missing DateTimes
  # before_save :maybe_update_dispatched_at_to_now, if: :pickup_confirmation_changed?
  before_save :maybe_update_out_for_delivery_at_to_delivered_at, if: :delivered_at_changed?
  before_save :set_delivery_appointment_on
  before_save :set_delivery_eta_on
  before_save :update_delivery_eta_on_to_out_for_delivery_at, if: :out_for_delivery_at_changed?
  before_save :set_quoted_delivery_eta_on, if: :picked_up_at_changed?
  before_save :maybe_book, if: :dispatched_at_changed?
  before_save :unbook, if: :canceled_at_changed?
  before_save :uncancel, if: :booked_at_changed?
  # Pricing
  before_save :set_total_charges
  before_save :set_total_cost
  before_save :build_commissions
  before_save :send_notification
  # Remove applied_rate when carrier changes
  before_save :remove_applied_rate, if: :will_save_change_to_broker_carrier_id?
  before_save :remove_applied_rate, if: :will_save_change_to_tracking_carrier_id?
  before_save :validate_applied_rate_association, if: :will_save_change_to_applied_rate_id?

  before_validation :assign_load_id, on: :create, if: -> { load_id.blank? }
  before_validation :sanitize_addresses_street
  before_validation :prettify_names
  before_validation :set_dispatcher
  before_validation :set_status

  belongs_to :pickup_request, inverse_of: :shipments, optional: true

  enum :status,
       {
         booked_quoted: 'booked_quoted',
         booked: 'booked',
         canceled: 'canceled',
         delivered: 'delivered',
         delivery_scheduled: 'delivery_scheduled',
         dispatched: 'dispatched',
         in_transit: 'in_transit',
         new_shipment: 'new_shipment',
         out_for_delivery: 'out_for_delivery',
         pending_delivery_appointment: 'pending_delivery_appointment',
         pickup_scheduled: 'pickup_scheduled',
         quoted: 'quoted'
       }

  monetize :carrier_charge_cents, allow_nil: true
  monetize :carrier_cost_cents, allow_nil: true
  monetize :total_cost_cents, allow_nil: true
  monetize :total_charges_cents, allow_nil: true
  monetize :value_cents, allow_nil: true

  normalizes :receiver_contact_email, :shipper_contact_email, with: ->(value) { value.downcase }
  normalizes(
    *REFERENCE_ATTRIBUTES,
    :receiver_contact_email,
    :receiver_contact_name,
    :shipper_contact_email,
    :shipper_contact_name,
    with: ->(value) { value.squish }
  )

  phony_normalize :shipper_contact_phone, default_country_code: 'US'
  phony_normalize :receiver_contact_phone, default_country_code: 'US'

  ransacker(:customer_pro) do
    Arel.sql(<<~SQL.squish)
      CASE
        WHEN "#{table_name}"."tracking_carrier_id" IS NULL THEN "#{table_name}"."pro"
        ELSE "#{table_name}"."tracking_carrier_pro"
      END
    SQL
  end

  ransacker(:load_id_text) { Arel.sql("CAST(\"#{table_name}\".\"load_id\" AS text)") }
  ransacker(:receiver_name) { address_name_sql(:receiver) }
  ransacker(:shipper_name) { address_name_sql(:shipper) }

  scope :accessible_by, ->(user) {
    if user&.customer?
      where(broker_customer: user.companyable)
    elsif !user&.broker?
      none
    elsif user.any_role?(:accounts_payable, :accounts_receivable, :dispatch)
      all
    else
      where(broker_customer_id: nil).or(where(broker_customer_id: user.broker_customer_sales_reps.select(:broker_customer_id)))
    end
  }
  scope :active,                        -> { not_canceled } # TODO: Remove, use :not_canceled
  scope :booked,                        -> { active.where.not(booked_at: nil).where(dispatched_at: nil) }
  scope :broker_customers_of,           ->(user_id) {
    where(broker_customer: User.find_by(id: user_id)&.broker_customers || BrokerCustomer.none)
  }
  scope :canceled_recently,             -> { where('canceled_at > ?', 1.day.ago) }
  scope :delivered_to,                  ->(zip_code) { joins(:receiver_address).merge(Address.with_zip_code(zip_code)) }
  scope :dispatched_by,                 ->(dispatcher_id) { where(dispatcher_id:) }
  scope :late,                          -> { where(id: late_per_promised_delivery_by).or(where(id: late_per_delivery_eta_on)).distinct }
  scope :late_per_delivery_eta_on,      -> { not_delivered.where(delivery_eta_on: ...Date.current) }
  scope :late_per_promised_delivery_by, -> { not_delivered.where(promised_delivery_by: ...Date.current) }
  scope :late_per_quoted_delivery_by,   -> { not_delivered.where(quoted_delivery_by: ...(Date.current + 3.days)) }
  scope :missed_pickup, -> {
    active.where(picked_up_at: nil, pickup_on: ...Setting.time_zone.today).where.not(pickup_driver_assigned_at: nil)
  }
  scope :missing_charge,                -> { active.where.not(id: pending_quotation).where(carrier_charge_cents: 0) }
  scope :missing_cost,                  -> { active.where.not(id: pending_quotation).where(carrier_cost_cents: 0) }
  scope :missing_delivery_appointment, -> {
                                         joins(:accessorials)
                                           .where(accessorials: { transponder_code: ['appointment_delivery', 'residential_delivery'] })
                                           .or(where.not(pending_appointment_since: nil))
                                           .pending_delivery
                                           .where(delivery_appointment_on: nil, delivery_appointment_at: nil)
                                       }
  scope :missing_delivery_eta_on,       -> { where(delivery_eta_on: ['', nil]) }
  scope :missing_pricing,               -> { active.missing_cost.or(active.missing_charge).where.not(picked_up_at: nil) }
  scope :missing_pro,                   -> { active.pending_delivery.where(pro: ['', nil]) }
  scope :not_late,                      -> { where.not(id: late) }
  scope :not_missing_delivery_eta_on,   -> { where.not(id: missing_delivery_eta_on) }
  scope :pending_delivery,              -> { active.where.not(picked_up_at: nil).not_delivered }
  scope :pending_departure,             -> { active.where.not(picked_up_at: nil).where(departed_origin_terminal_at: nil).not_delivered }
  scope :pending_dispatch,              -> {
    active.where.not(broker_carrier: nil).where(dispatched_at: nil, picked_up_at: nil, out_for_delivery_at: nil).not_delivered
  }
  scope :pending_found,                 -> { active.pending_delivery.where.not(lost_on: nil) }
  scope :pending_pickup,                -> { active.where.not(dispatched_at: nil).where(picked_up_at: nil) }
  scope :pending_quotation,             -> {
    where(broker_carrier: nil, canceled_at: nil).or(where(broker_carrier: nil).where(id: canceled_recently))
  }
  scope :shipped_from, ->(zip_code) { joins(:shipper_address).merge(Address.with_zip_code(zip_code)) }
  scope :pending_quotation_or_canceled_recently, -> { active.pending_quotation.or(canceled_recently) }

  validates :load_id, presence: true, uniqueness: true

  validate :validate_future_pickup_by, if: -> { dispatch_pickup }
  validate :validate_reference_attributes
  validate :validate_past_or_present_attributes
  validate :validate_pro_and_tracking_carrier_pro

  accepts_nested_attributes_for :pickup_request, update_only: true
  accepts_nested_attributes_for :receiver_address
  accepts_nested_attributes_for :shipper_address

  def applied_rate_uid=(rate_uid)
    rate = Rate.find_by(uid: rate_uid)
    return if rate.blank?

    self.carrier_cost = rate.cost
    self.applied_rate = rate
  end

  def booked_at=(val)
    super(val == 'now' ? Time.current : val)
  end

  def broker_carrier_bol_requires_tracking_number? = broker_carrier.present? && broker_carrier.bol_requires_tracking_number?

  def calculated_freight_classes?
    return !applied_rate.declared_freight_classes? if applied_rate.present?

    return broker_customer.always_show_quotes_based_on_calculated_classes? if broker_customer.present?

    false
  end

  def canceled_at=(val)
    super(val == 'now' ? Time.current : val)
  end

  # Returns the actual carrier rather than any broker associated
  def carrier
    return if broker_carrier.blank?

    broker_carrier.carrier.acts_as_broker? ? tracking_carrier : broker_carrier.carrier
  end

  def destroy_stale_rates
    rates.where.not(id: [applied_rate_id, *pickups.pluck(:rate_id)].compact).where.not(shipment_fingerprint: fingerprint).destroy_all
  end

  def dispatcher_full_name = dispatcher&.full_name

  def dispatch_incomplete?
    true_pickup_confirmation = tracking_carrier.blank? ? pickup_confirmation : tracking_carrier_pickup_confirmation
    return true if broker_carrier.present? && dispatched_at.present? && true_pickup_confirmation.blank? && (dispatched_at < 15.minutes.ago)

    false
  end

  # @return [BrokerCarrier::ActiveRecord_Relation]
  def eligible_broker_carriers(user_type = :customer) = broker_customer&.eligible_broker_carriers(user_type) || BrokerCarrier.blanket

  def eligible_discussable_contacts
    contacts = if broker_customer.present?
                 Contact.where(id: broker_customer.contacts.customer.select(:id))
                        .or(Contact.where(id: broker_customer.dispatchers.select(:contact_id)))
                        .or(Contact.where(id: broker_customer.sales_reps.select(:contact_id)))
               else
                 Contact.where(id: User.broker.with_role(:dispatch).select(:contact_id))
               end
    contacts = contacts.or(Contact.where(id: updated_by.contact_id)) if updated_by.present?
    return contacts if contacts.exists?

    Contact.where(id: User.broker.with_role(:root).select(:contact_id))
  end

  def missing_delivery_eta_on? = delivery_eta_on.blank?
  def total_accessorial_charge = shipment_accessorials.sum_charges
  def total_accessorial_cost = shipment_accessorials.sum_costs
  def profit = total_charges - total_cost
  def margin = ("#{((1 - (total_cost / total_charges)) * 100).round(1)}%" unless total_charges.zero?)
  def delivered? = delivered_at.present?

  def delivered_in_days
    return 'unknown' if picked_up_at.blank? || delivered_at.blank?
    return 'unknown' if delivered_at < picked_up_at

    picked_up_at.to_date.business_days_until(delivered_at.to_date)
  end

  def delivery_from = Shipment::DeliveryDateService.new(shipment: self).delivery_from

  def delivery_by = Shipment::DeliveryDateService.new(shipment: self).delivery_by

  def missed_pickup? = !canceled? && !picked_up? && pickup_driver_assigned_at.present? && pickup_on&.before?(Setting.time_zone.today)

  def picked_up? = picked_up_at.present?

  def pickup_from
    return if pickup_on.blank? || pickup_hours_start_at.blank? || shipper_address&.time_zone.blank?

    formatted_offset = Time.zone.now.in_time_zone(shipper_address.time_zone.name).formatted_offset
    Time.zone.parse("#{pickup_on} #{pickup_hours_start_at} #{formatted_offset}").in_time_zone(shipper_address.time_zone)
  end

  def pickup_by
    return if pickup_on.blank? || pickup_hours_end_at.blank? || shipper_address&.time_zone.blank?

    formatted_offset = Time.zone.now.in_time_zone(shipper_address.time_zone.name).formatted_offset
    Time.zone.parse("#{pickup_on} #{pickup_hours_end_at} #{formatted_offset}")
  end

  def pending_departure?
    return false if picked_up_at.blank? || delivered_at.present?

    picked_up_at < 52.hours.ago ? departed_origin_terminal_at.blank? : false
  end

  def late?
    return false if delivered_at.present?
    return pickup_by.present? && pickup_by < Time.current if picked_up_at.blank?

    @late ||= late_per_delivery_schedule? || (promised_delivery_by.present? && Date.current > promised_delivery_by)
  end

  def customer_pro = tracking_carrier_id.present? ? tracking_carrier_pro : pro

  def late_since
    return if delivered_at.present?
    return (pickup_by if pickup_by&.past?) if picked_up_at.blank?

    [late_per_delivery_schedule_since, promised_delivery_by_late_since].compact.select(&:past?).min
  end

  def accessorial_codes = selected_accessorials.map { |accessorial| accessorial.code.presence || accessorial.transponder_code }

  def accessorial_codes=(codes)
    codes = codes.split(',').map(&:strip) if codes.is_a?(String)
    self.accessorials = Accessorial.eligible(broker_customer:).where(code: codes).to_a.uniq(&:code)
  end

  def assumed_accessorials = @assumed_accessorials ||= BuildAssumedAccesorialsService.new(shipment: self).call

  def combined_accessorials
    (selected_accessorials + assumed_accessorials).uniq { |accessorial| accessorial.transponder_code || accessorial }
  end

  def combined_transponder_accessorial_codes = combined_accessorials.filter_map(&:transponder_code).uniq
  def selected_accessorials = shipment_accessorials.reject(&:marked_for_destruction?).filter_map(&:accessorial)

  def suggested_accessorials
    transponder_codes = selected_accessorials.filter_map(&:transponder_code)

    assumed_accessorials.reject { |accessorial| transponder_codes.include?(accessorial.transponder_code) }
  end

  def freight_classes(use_declared_freight_class:) = items.map { |item| item.api_freight_class(use_declared_freight_class:) }

  def calculated_freight_classes = @calculated_freight_classes ||= freight_classes(use_declared_freight_class: false)

  def declared_freight_classes = @declared_freight_classes ||= freight_classes(use_declared_freight_class: true)

  def incomplete? = [shipper_address, receiver_address].any? { !it.full_address? || it.name.blank? }

  def whodunnit(column)
    raise ArgumentError, "Column \"#{column}\" doesn't exist" if self.class.column_names.exclude?(column)

    audits.includes(:user).select { |audit| audit.audited_changes.keys.include?('total_cost_cents') }.last&.user || nil
  end

  def total_weight = items.sum(:weight)

  def total_pieces = items.sum(:quantity)

  def total_cubic_ft(rounded:)
    return if items.any? { |item| item.cubic_ft(rounded: false).blank? }

    value = items.sum { |item| item.cubic_ft(rounded: false) * item.quantity }
    return value unless rounded

    value.ceil
  end

  def total_density(rounded:)
    return if items.any? { |item| item.density(rounded: false).blank? }

    total_density = items.sum { |item| item.density(rounded: false) }
    rounded ? format('%0.2f', total_density).to_f : total_density
  end

  def longest_dimension
    return @longest_dimension if @longest_dimension
    return if items.map(&:w).include?(nil) || items.map(&:l).include?(nil)

    longest_l = items.max_by(&:l).l
    longest_w = items.max_by(&:w).w
    @longest_dimension = [longest_l, longest_w].max
  end

  def flattened_items
    @flattened_items ||= items.flat_map do |item|
      weight = item.quantity > 1 ? item.weight.to_f / item.quantity : item.weight

      Array.new(item.quantity) { item.dup.tap { |flattened_item| flattened_item.assign_attributes(quantity: 1, weight:) } }
    end
  end

  def accessible_by?(user)
    if user.broker?
      return true if broker_customer.blank?

      return user.any_role?(
        :accounts_payable,
        :accounts_receivable,
        :dispatch
      ) || broker_customer.sales_reps.include?(user)
    end

    user.customer? && broker_customer == user.companyable
  end

  def to_param = load_id.to_s

  # @return [BrokerCarrier::ActiveRecord_Relation]
  def valid_broker_carriers_for_quotation(user_type = :customer)
    broker_carrier_ids = []
    broker_carrier_ids += if broker_customer.blank?
                            BrokerCarrier.blanket.api_configured.ids
                          else
                            broker_customer.eligible_broker_carriers(user_type).api_configured.ids
                          end

    broker_carrier_ids += if broker_customer.blank?
                            PricingRule.where(broker_carrier: BrokerCarrier.blanket.api_unconfigured.select(:id)).pluck(:broker_carrier_id)
                          else
                            PricingRule.where(broker_carrier: broker_customer.eligible_broker_carriers(user_type)).pluck(:broker_carrier_id)
                          end

    BrokerCarrier.where(id: broker_carrier_ids)
  end

  def requires_charges_confirmed_on_receivables?
    broker_customer&.requires_charges_confirmed_on_receivables ||
      Setting.requires_charges_confirmed_on_receivables
  end

  def undocumentable_reasons
    {}.tap do |builder|
      DOCUMENTABLE_TYPES.each do |documentable_type|
        service = "DocumentableService::Shipment::#{documentable_type.to_s.camelcase}".constantize.new(self)

        missing_requirements = service.missing_requirements
        next if missing_requirements.empty?

        builder[documentable_type] = [].tap do |reasons_builder|
          missing_requirements.map do |requirement|
            reasons_builder << "#{self.class.human_attribute_name(requirement).downcase.upcase_first} is invalid"
          end
        end
      end
    end
  end

  def users_to_notify
    user_ids = (broker_customer&.sales_reps&.ids || []) +
               (User.broker.with_role('dispatch')&.ids || []) +
               (User.broker.with_role('root')&.ids || [])

    user_ids -= User.broker.with_role('notifications:-dispatch')&.ids || []

    if updated_by.present?
      if updated_by.receive_notifications_from_self?
        user_ids << updated_by.id
      else
        user_ids -= [updated_by.id]
      end
    end

    User.distinct.active.where(id: user_ids)
  end

  private

  def assign_load_id
    self.class.lock_load_ids
    self.load_id = self.class.last_load_id + 1
  end

  def build_commissions
    return unless broker_customer.present? && [total_charges_cents, total_cost_cents].all?(&:positive?)

    return if %i[broker_customer_id total_charges_cents total_cost_cents]
              .map { |attribute| public_send("will_save_change_to_#{attribute}?") }
              .none?(true)

    if commissions.present?
      if commissions.pluck(:paid).include?(true)
        errors.add(:base, 'Pricing cannot be updated because commission(s) have already been paid')
      else
        commissions.destroy_all
      end
    end

    broker_customer.broker_customer_sales_reps.find_each do |broker_customer_sales_rep|
      amount = profit * (broker_customer_sales_rep.commission_percent.to_f / 100).round(2)
      next if amount.zero?

      commissions.build(user_id: broker_customer_sales_rep.user_id, amount:)
    end
  end

  def late_per_delivery_schedule?
    return Time.current > delivery_appointment_at if delivery_appointment_at.present?
    return Date.current > delivery_appointment_on if delivery_appointment_on.present?

    delivery_eta_on.present? && Date.current > delivery_eta_on
  end

  def late_per_delivery_schedule_since
    return delivery_appointment_at if delivery_appointment_at.present?

    (delivery_appointment_on || delivery_eta_on)&.tomorrow&.beginning_of_day
  end

  def promised_delivery_by_late_since = promised_delivery_by && promised_delivery_by.to_date.tomorrow.beginning_of_day

  def sanitize_addresses_street
    [receiver_address, shipper_address].each do |address|
      next unless address&.street.present? && address.street.strip.upcase.start_with?('C/O')

      address.name = "#{address.name} #{address.street}".strip
      address.street = address.street2
      address.street2 = nil
    end
  end

  def set_dispatcher
    return if dispatcher&.broker?

    preferred_dispatchers = broker_customer&.dispatchers.presence || User.active.dispatchers

    self.dispatcher = preferred_dispatchers.order(Arel.sql('RANDOM()')).take
  end

  def set_status
    self.status = if canceled_at.present?
                    :canceled
                  elsif delivered_at.present?
                    :delivered
                  elsif out_for_delivery_at.present?
                    :out_for_delivery
                  elsif delivery_appointment_at.present? || delivery_appointment_on.present?
                    :delivery_scheduled
                  elsif pending_appointment_since.present?
                    :pending_delivery_appointment
                  elsif picked_up_at.present?
                    :in_transit
                  elsif pickup_confirmation.present? && pickup_by.present?
                    :pickup_scheduled
                  elsif dispatched_at.present?
                    :dispatched
                  elsif booked_at.present? && total_charges.present?
                    :booked_quoted
                  elsif total_charges.present?
                    :quoted
                  elsif booked_at.present?
                    :booked
                  else
                    :new_shipment
                  end
  end

  def validate_future_pickup_by
    return unless pickup_by

    errors.add(:pickup_on, 'date and time must be in the future') if pickup_by < Time.current
  end

  def validate_reference_attributes
    REFERENCE_ATTRIBUTES.each do |attribute|
      next unless public_send("#{attribute}_changed?")

      value = public_send(attribute)
      next if value.blank?

      case value.scan(/[a-zA-Z]+/).join.downcase
      when 'none' then errors.add(attribute, 'cannot be “none”')
      when 'verbal' then errors.add(attribute, 'cannot be “verbal”')
      end

      ['bol', 'pro', 'Ref:', 'P/O', 'PO', 'P/U', 'S/O', 'SO', '#'].each do |prefix|
        matched_prefix = value.match(/\A#{Regexp.escape(prefix)}/i)
        next if matched_prefix.blank?

        errors.add(attribute, "cannot start with “#{matched_prefix}”")
      end
    end
  end

  def validate_past_or_present_attributes
    now = Time.current

    %i[delivered_at out_for_delivery_at picked_up_at pickup_driver_assigned_at].each do |attribute|
      val = public_send(attribute)
      next unless val.present? && val > now

      errors.add(attribute, 'cannot be in the future')
    end
  end

  def validate_pro_and_tracking_carrier_pro
    return unless (pro_changed? || tracking_carrier_pro_changed?) && broker_carrier.present? && pro.present?

    errors.add(:pro, :invalid_for_carrier, carrier: broker_carrier.carrier.name) unless broker_carrier.carrier.valid_tracking_number?(pro)

    return if tracking_carrier.blank?

    if tracking_carrier_pickup_confirmation.present? && tracking_carrier_pickup_confirmation == pickup_confirmation
      errors.add(
        :tracking_carrier_pickup_confirmation,
        "cannot match pickup ref #{pickup_confirmation} from #{broker_carrier.carrier.name}"
      )
    end

    errors.add(:tracking_carrier_pro, :matches_pro, carrier: broker_carrier.carrier.name) if tracking_carrier_pro == pro
  end

  def remove_tracking_events = tracking_events.destroy_all

  def validate_applied_rate_association
    return if applied_rate.blank?

    unless Rate.lock.exists?(applied_rate.id)
      errors.add(:applied_rate, :stale)
      throw(:abort)
    end

    if applied_rate.shipment_fingerprint != fingerprint
      errors.add(:rate, 'Rate fingerprint and shipment fingerprint do not match')
      return
    end

    self.carrier_cost = applied_rate.cost
    self.carrier_charge = broker_customer.carrier_charge_calculator(carrier_cost: applied_rate.cost, shipment: self) || 0

    self.broker_carrier = applied_rate.broker_carrier
    self.tracking_carrier = applied_rate.tracking_carrier

    self.quote_id = applied_rate.reference
    self.quoted_delivery_by = applied_rate.transit_days.to_i.business_days.after(pickup_on || Time.current)

    return unless updated_by.present? && updated_by.companyable.is_a?(BrokerCustomer)

    total_charges = broker_customer.carrier_charge_calculator(carrier_cost: applied_rate.cost, shipment: self)

    total_charges += accessorials.where.not(upcharge_cents: 0).sum(:upcharge_cents) if total_charges.present?

    self.total_charges = total_charges || 0
  end

  # Remove applied_rate when carrier changes
  def remove_applied_rate = self.applied_rate = nil

  def recalculate_accessorials
    eligible_accessorials = Accessorial.eligible(broker_customer:).to_a

    shipment_accessorials.each do |shipment_accessorial|
      eligible_accessorial = eligible_accessorials.find { |accessorial| accessorial.overrides?(shipment_accessorial.accessorial) }
      shipment_accessorial.accessorial = eligible_accessorial if eligible_accessorial.present?
    end
  end

  def maybe_sync_broker_carrier_pickup_confirmation_and_pro
    return if broker_carrier.blank?
    return unless broker_carrier.pickup_number_is_tracking_number?

    self.pickup_confirmation = pro if pickup_confirmation.blank? && pro.present?
    self.pro = pickup_confirmation if pro.blank? && pickup_confirmation.present?
  end

  def maybe_sync_tracking_carrier_pickup_confirmation_and_tracking_carrier_pro
    return if tracking_carrier.blank?
    return unless tracking_carrier.pickup_number_is_tracking_number?

    if tracking_carrier_pickup_confirmation.blank? && tracking_carrier_pro.present?
      self.tracking_carrier_pickup_confirmation = tracking_carrier_pro
    end

    return unless tracking_carrier_pro.blank? && tracking_carrier_pickup_confirmation.present?

    self.tracking_carrier_pro = tracking_carrier_pickup_confirmation
  end

  # Remove tracking_carrier_* information when changed from broker to carrier
  def maybe_remove_tracking_carrier
    return if broker_carrier.blank?

    self.tracking_carrier = nil unless broker_carrier.carrier.acts_as_broker?
  end

  def maybe_remove_tracking_carrier_pickup_confirmation
    return if broker_carrier.blank?

    self.tracking_carrier_pickup_confirmation = nil unless broker_carrier.carrier.acts_as_broker?
  end

  def maybe_remove_tracking_carrier_pro
    return if broker_carrier.blank?

    self.tracking_carrier_pro = nil unless broker_carrier.carrier.acts_as_broker?
  end

  # Fill in missing DateTimes
  def maybe_update_out_for_delivery_at_to_delivered_at
    self.out_for_delivery_at = delivered_at if out_for_delivery_at.blank?
  end

  def maybe_update_dispatched_at_to_now
    self.dispatched_at = Time.current if dispatched_at.blank?
  end

  def set_delivery_appointment_on
    return unless delivery_appointment_on.blank? && delivery_appointment_at.present?

    self.delivery_appointment_on = delivery_appointment_at.in_time_zone(shipper_address.time_zone).to_date
  end

  def set_delivery_eta_on
    return unless delivery_eta_on.blank? && delivery_appointment_on.present?

    self.delivery_eta_on = delivery_appointment_on
  end

  def maybe_book
    self.booked_at = dispatched_at if booked_at.blank?
  end

  def unbook = self.booked_at = nil

  def uncancel = self.canceled_at = nil

  def update_delivery_eta_on_to_out_for_delivery_at
    self.delivery_eta_on = out_for_delivery_at.to_date if delivery_eta_on.blank? && out_for_delivery_at.present?
  end

  def set_quoted_delivery_eta_on
    return self.quoted_delivery_eta_on = nil if picked_up_at.blank? || applied_rate&.transit_days.blank?

    picked_up_on = picked_up_at.in_time_zone(shipper_address.time_zone).to_date

    self.quoted_delivery_eta_on = applied_rate.transit_days.business_days.after(picked_up_on)
  end

  # Prettify
  def prettify_name(address)
    name = address.name
    return if name.blank? || !address.name_changed?
    return if name == broker_customer&.customer&.name
    return unless (name == name.downcase) || (name == name.upcase)

    address.name = TitleCase.call(name)
  end

  def prettify_names = [receiver_address, shipper_address].compact.each { prettify_name(it) }

  # Pricing
  def set_total_charges
    return if carrier_charge.blank?

    self.total_charges = carrier_charge + total_accessorial_charge
  end

  def set_total_cost
    return if carrier_charge.blank?

    self.total_cost = carrier_cost + total_accessorial_cost
  end

  # Notifications
  def notify_of_new_shipment
    return if Rails.env.test?

    ShipmentNotifier.with(actor: updated_by, attribute_changed: :new_shipment, shipment: self).deliver(users_to_notify)
  end

  def send_notification
    changed_attributes.each_key do |key|
      return false if !UserMailer.respond_to?(key) || changes[key][1].blank?

      notification = ShipmentNotifier.with(actor: updated_by, attribute_changed: key, shipment: self)
      return notification.deliver(dispatcher) if key == 'dispatcher_id'

      notification.deliver(users_to_notify)
    end
  end
end
