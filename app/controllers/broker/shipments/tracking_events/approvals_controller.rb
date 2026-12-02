class Broker::Shipments::TrackingEvents::ApprovalsController < Broker::Shipments::BaseController
  before_action :set_tracking_event

  def create
    authorize!(@tracking_event)

    unless @tracking_event.approve(current_user)
      redirect_to([:broker, @shipment, :tracking_events], alert: t('.failure'))
      return
    end

    redirect_to([:broker, @shipment, :tracking_events], notice: t('.success'))
  end

  private

  def set_tracking_event = @tracking_event = @shipment.tracking_events.unapproved.find(params.expect(:tracking_event_id))
end
