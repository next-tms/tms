class TrackingEvent < ApplicationRecord
  include DiscussableTopic

  DISCUSSABLE_EVENT_CODES = [
    'arrived_at_terminal',
    'delivered',
    'delivery_appointment_scheduled',
    'departed',
    'found',
    'located',
    'lost',
    'out_for_delivery',
    'pending_delivery_appointment',
    'picked_up',
    'pickup_driver_assigned',
    'pickup_information_received_by_carrier',
    'pickup_information_sent_to_carrier',
    'sailed',
    'trailer_closed',
    'trailer_unloaded'
  ].freeze
  SHIPMENT_ATTRIBUTES = {
    'delivered' => :delivered_at,
    'departed_origin_terminal' => :departed_origin_terminal_at,
    'out_for_delivery' => :out_for_delivery_at,
    'pending_delivery_appointment' => :pending_appointment_since,
    'picked_up' => :picked_up_at
  }.freeze

  attr_writer :at_without_time_zone_string

  after_create_commit :notify_approvers, unless: :approved?

  belongs_to :address, optional: true
  belongs_to :approved_by, class_name: 'User', optional: true
  belongs_to_orm :country, class_name: 'Grid::ORM::Country', foreign_key: :country_alpha2
  belongs_to_orm :event, class_name: 'Transponder::ORM::Event', foreign_key: :event_code
  belongs_to_orm :region, class_name: 'Grid::ORM::Region', foreign_key: :region_iso31662
  belongs_to :shipment
  belongs_to :terminal, optional: true
  belongs_to :user, optional: true

  scope :approved, -> { where.not(approved_at: nil) }
  scope :unapproved, -> { where(approved_at: nil) }
  scope :visible, -> { approved.where(public: true) }

  validates :time_zone_name, presence: true

  accepts_nested_attributes_for :address, allow_destroy: false, reject_if: :all_blank

  def apply_to_shipment = SHIPMENT_ATTRIBUTES[event_code]&.then { |attribute| shipment[attribute] ||= at }

  def approve(approved_by)
    assign_attributes(approved_at: Time.current, approved_by:)
    apply_to_shipment
    shipment.updated_by = approved_by

    transaction { (save && shipment.save) || raise(ActiveRecord::Rollback) }
  end

  def approved? = approved_at.present?
  def approvers = shipment.users_to_notify.select { |user| TrackingEventPolicy.new(self, authorizable: user).apply(:manage?) }
  def build_discussable_topic? = DISCUSSABLE_EVENT_CODES.include?(event_code)
  def contact_scope = :broker

  def discussable_topic_description
    key = [:discussion_topics, self.class.name.underscore.to_sym, event_code].join('.')
    args = { city:, country_alpha2: country.alpha2, model_name: Shipment.model_name.human, region_abbreviation: region.abbreviation }

    I18n.t(key, **args)
  end

  def discussion
    shipment&.discussion
  end

  def pretty_location
    "#{city}, #{region.abbreviation}"
  end

  def time_zone
    return if time_zone_name.blank?

    ActiveSupport::TimeZone.new(time_zone_name)
  end

  def visible? = approved? && public?

  private

  def notify_approvers = TrackingEventNotifier.with(record: self, shipment:).deliver(approvers)
end
