class RatesChannel < ApplicationCable::Channel
  extend Turbo::Streams::Broadcasts
  extend Turbo::Streams::StreamName
  include Turbo::Streams::StreamName::ClassMethods

  def subscribed
    stream_name = verified_stream_name_from_params
    return reject if stream_name.blank?

    stream_from(stream_name)

    shipment_param, _rates, user_type = stream_name.split(':')

    transmit(Shipment::RatesStream.new(GlobalID::Locator.locate(shipment_param), user_type.to_sym).turbo_streams)
  end
end
