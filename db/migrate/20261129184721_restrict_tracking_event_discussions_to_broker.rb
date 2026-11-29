class RestrictTrackingEventDiscussionsToBroker < ActiveRecord::Migration[8.1]
  class DiscussionTopic < ActiveRecord::Base
    self.table_name = 'discussion_topics'
  end

  class NoticedEvent < ActiveRecord::Base
    self.table_name = 'noticed_events'
  end

  class NoticedNotification < ActiveRecord::Base
    self.table_name = 'noticed_notifications'
  end

  class TrackingEvent < ActiveRecord::Base
    self.table_name = 'tracking_events'
  end

  class User < ActiveRecord::Base
    self.table_name = 'users'
  end

  BROKER_EVENT_CODES = ['delivery_appointment_scheduled', 'found', 'lost'].freeze

  def up
    tracking_event_discussion_topics.update_all(contact_scope: 'broker')

    comment_events = NoticedEvent.where(type: 'CommentNotifier')

    NoticedNotification
      .where(
        event_id: comment_events.select(:id),
        recipient_id: User.where.not(companyable_type: nil).select(:id),
        recipient_type: 'User'
      )
      .delete_all

    comment_events.find_each do |comment_event|
      comment_event.update_columns(notifications_count: NoticedNotification.where(event_id: comment_event.id).count)
    end
  end

  def down
    tracking_event_discussion_topics
      .where
      .not(
        topic_id: TrackingEvent.where(event_code: BROKER_EVENT_CODES).select(:id)
      )
      .update_all(contact_scope: 'any')
  end

  private

  def tracking_event_discussion_topics = DiscussionTopic.where(topic_type: 'TrackingEvent')
end
