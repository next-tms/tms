class UnsubscribesController < ApplicationController
  before_action :set_subscription

  rescue_from ActiveRecord::RecordInvalid, ActiveSupport::MessageVerifier::InvalidSignature, with: :unauthorized

  skip_forgery_protection only: :create

  def show = stale?(@subscription)

  def create
    @subscription.cancel!

    render(:show)
  end

  private

  def set_subscription = @subscription = Subscription.find_or_initialize_by_token!(params.expect(:token))
end
