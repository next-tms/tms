class Broker::Shipments::DiscussionTopics::BaseController < Broker::Shipments::BaseController
  before_action :set_discussion_topic

  private

  def set_discussion_topic = @discussion_topic = @shipment.discussion_topics.find(params.expect(:discussion_topic_id))
end
