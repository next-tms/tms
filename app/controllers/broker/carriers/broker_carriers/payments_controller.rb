class Broker::Carriers::BrokerCarriers::PaymentsController < Broker::Carriers::BrokerCarriers::BaseController
  before_action :set_payments

  def index
    authorize!(Payment, to: :index?)

    @q = @payments
         .includes(:payment_transactions, broker_carrier: [:carrier, { broker_customer: :customer }])
         .ransack(params[:q], auth_object: current_user)
    @q.sorts = 'due_on desc' if @q.sorts.blank?
    @pagy, @payments = pagy(@q.result)

    stale?(@broker_carrier, @payments)
  end

  private

  def set_payments = @payments = authorized_scope(@broker_carrier.payments)
end
