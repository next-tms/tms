class Broker::Shipments::DiscussionsController < Broker::Shipments::BaseController
  def show
    authorize!(@shipment, to: :view?)

    discussion_topics = @shipment.discussion_topics.includes(:topic, comments: :contact, discussion: :subject).order(created_at: :desc)
    @pagy, @discussion_topics = pagy(discussion_topics)

    subscriptions = Subscription.where(record: @shipment.discussion).or(@discussion_topics.subscriptions)

    stale?(@shipment, @discussion_topics, @discussion_topics.comments, subscriptions)
  end
end
