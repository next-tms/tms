class Broker::Shipments::DiscussionTopics::CommentsController < Broker::Shipments::DiscussionTopics::BaseController
  def create
    authorize!(@shipment, to: :view?)

    @comment = @discussion_topic.comments.new(comment_params)
    @comment.contact = current_user.contact

    render(:create, status: :unprocessable_content) unless @comment.save
  end

  private

  def comment_params = params.expect(comment: [:body])
end
