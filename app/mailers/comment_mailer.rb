class CommentMailer < ApplicationMailer
  def created
    @comment = params[:record]
    @message = params[:notification].event.message
    @url = polymorphic_url([:broker, @comment.discussion_topic.discussion.subject, :discussion])

    unsubscribe_from(@comment.discussion_topic)

    mail(
      reply_to: email_address_with_name(@comment.contact.email, @comment.contact.full_name),
      subject: @message,
      to: email_address_with_name(params[:recipient].email, params[:recipient].full_name)
    )
  end
end
