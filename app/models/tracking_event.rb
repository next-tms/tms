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

  attr_writer :at_without_time_zone_string

  belongs_to :address, optional: true
  accepts_nested_attributes_for :address, allow_destroy: false, reject_if: :all_blank

  belongs_to_orm :country, class_name: 'Grid::ORM::Country', foreign_key: :country_alpha2
  belongs_to_orm :event, class_name: 'Transponder::ORM::Event', foreign_key: :event_code
  belongs_to_orm :region, class_name: 'Grid::ORM::Region', foreign_key: :region_iso31662
  belongs_to :shipment
  belongs_to :terminal, optional: true
  belongs_to :user, optional: true

  validates :time_zone_name, presence: true

  def build_discussable_topic? = DISCUSSABLE_EVENT_CODES.include?(event_code)

  def contact_scope
    case event_code
    when 'delivery_appointment_scheduled', 'found', 'lost' then :broker
    else
      :any
    end
  end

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
end
