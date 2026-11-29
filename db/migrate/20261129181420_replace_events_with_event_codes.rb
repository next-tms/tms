class ReplaceEventsWithEventCodes < ActiveRecord::Migration[8.1]
  class Event < ActiveRecord::Base
    self.table_name = 'events'
  end

  class TrackingEvent < ActiveRecord::Base
    self.table_name = 'tracking_events'
  end

  CODES = [
    'arrived_at_terminal',
    'delayed_due_to_weather',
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
    'pickup_scheduled',
    'sailed',
    'trailer_closed',
    'trailer_unloaded'
  ].freeze

  def change
    add_column :tracking_events, :event_code, :string

    reversible do |direction|
      direction.up { fill_event_codes }
      direction.down { fill_event_ids }
    end

    change_column_null :tracking_events, :event_code, false
    add_index :tracking_events, :event_code

    remove_reference :tracking_events, :event, foreign_key: true, index: true

    drop_table :events do |t|
      t.string :active_shipping_code
      t.timestamps
      t.string :name
      t.boolean :public_by_default, default: true, null: false
    end
  end

  private

  def code(event)
    raise "Event #{event.id} #{event.active_shipping_code.inspect} has no event code" if CODES.exclude?(event.active_shipping_code)

    event.active_shipping_code
  end

  def fill_event_codes
    Event.all.to_h { |event| [event.id, code(event)] }.each do |event_id, event_code|
      TrackingEvent.where(event_id:).update_all(event_code:)
    end
  end

  def fill_event_ids
    CODES.each do |event_code|
      event = Event.create!(active_shipping_code: event_code, name: event_code.humanize(capitalize: false))

      TrackingEvent.where(event_code:).update_all(event_id: event.id)
    end

    change_column_null :tracking_events, :event_id, false
  end
end
