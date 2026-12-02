class TrackingEventMailer < ApplicationMailer
  helper :date_time

  def created
    @message = params[:notification].event.message
    @tracking_event = params[:record]
    @url = polymorphic_url([:broker, @tracking_event.shipment, :tracking_events])

    unsubscribe_from(@tracking_event.shipment.discussion) if @tracking_event.shipment.discussion

    mail(subject: @message, to: email_address_with_name(params[:recipient].email, params[:recipient].full_name))
  end
end
