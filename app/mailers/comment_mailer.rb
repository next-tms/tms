class CommentMailer < ApplicationMailer
  def created
    @comment = params[:record]
    @message = params[:notification].event.message
    subscription = Subscription.new(contact: params[:recipient].contact, record: @comment.discussion_topic)
    @unsubscribe_url = unsubscribe_url(token: subscription.token)
    @url = polymorphic_url([:broker, @comment.discussion_topic.discussion.subject, :discussion])

    headers['List-Unsubscribe'] = "<#{@unsubscribe_url}>"
    headers['List-Unsubscribe-Post'] = 'List-Unsubscribe=One-Click'

    mail(
      reply_to: email_address_with_name(@comment.contact.email, @comment.contact.full_name),
      subject: @message,
      to: email_address_with_name(params[:recipient].email, params[:recipient].full_name)
    )
  end
end
