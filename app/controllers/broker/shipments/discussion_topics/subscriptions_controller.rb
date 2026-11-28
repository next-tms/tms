class Broker::Shipments::DiscussionTopics::SubscriptionsController < Broker::Shipments::DiscussionTopics::BaseController
  before_action :set_subscription

  def create
    authorize!(@shipment, to: :view?)

    @subscription.activate!

    redirect_to([:broker, @shipment, :discussion])
  end

  def destroy
    authorize!(@shipment, to: :view?)

    @subscription.cancel!

    redirect_to([:broker, @shipment, :discussion])
  end

  private

  def set_subscription = @subscription = @discussion_topic.subscriptions.find_or_initialize_by(contact: current_user.contact)
end
