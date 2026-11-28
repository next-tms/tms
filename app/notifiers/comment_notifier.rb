class CommentNotifier < BaseNotifier
  delegate :contact, :discussion_topic, to: :record

  def mailer_class(_notification = nil) = CommentMailer
  def mailer_method(_notification = nil) = :created
  def mailer_params(_notification = nil) = {}
  def message = I18n.t('notifiers.comment_notifier.message', name: contact.full_name, topic: discussion_topic.discussable_topic_description)
  def notification_subject = message
  def notification_type = 'comment:created'
  def raw_content = ApplicationController.render(partial: 'comments/notification', locals: { comment: record, message:, url: })
  def url = polymorphic_path([:broker, discussion_topic.discussion.subject, :discussion])
end
