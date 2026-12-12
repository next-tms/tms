class SyncTransponderCarriersJob < ApplicationJob
  def perform
    Carrier.where.not(transponder_id: nil).find_each do |carrier|
      carrier.save || Sentry.capture_message("Carrier #{carrier.id} not synced: #{carrier.errors.full_messages.to_sentence}")
    end
  end
end
