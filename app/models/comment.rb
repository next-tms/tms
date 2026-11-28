class Comment < ApplicationRecord
  after_create_commit :notify_subscribers

  belongs_to :contact
  belongs_to :discussion_topic

  validates :body, presence: true

  def recipients = User.active.where(contact_id: discussion_topic.subscribers.select(:id)).where.not(contact_id:)

  private

  def notify_subscribers = CommentNotifier.with(record: self).deliver(recipients)
end
