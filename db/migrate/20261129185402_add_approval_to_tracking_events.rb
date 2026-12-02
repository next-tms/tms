class AddApprovalToTrackingEvents < ActiveRecord::Migration[8.1]
  class TrackingEvent < ActiveRecord::Base
    self.table_name = 'tracking_events'
  end

  def change
    add_column :tracking_events, :approved_at, :datetime
    add_index :tracking_events, :approved_at
    add_reference :tracking_events, :approved_by, foreign_key: { to_table: :users }

    reversible { |direction| direction.up { TrackingEvent.update_all(approved_at: TrackingEvent.arel_table[:created_at]) } }
  end
end
