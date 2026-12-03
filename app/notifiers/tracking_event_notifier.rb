class TrackingEventNotifier < BaseNotifier
  required_params :shipment

  def mailer_class(_notification = nil) = TrackingEventMailer
  def mailer_method(_notification = nil) = :created
  def mailer_params(_notification = nil) = {}

  def message
    I18n.t(
      'notifiers.tracking_event_notifier.message',
      event: I18n.t(record.event_code, scope: :events),
      load_id: params[:shipment].load_id,
      model_name: Shipment.model_name.human
    )
  end

  def notification_subject = message
  def notification_type = 'tracking_event:created'
  def url = polymorphic_path([:broker, params[:shipment], :tracking_events])
end
