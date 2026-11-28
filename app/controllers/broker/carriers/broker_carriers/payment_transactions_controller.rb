class Broker::Carriers::BrokerCarriers::PaymentTransactionsController < Broker::Carriers::BrokerCarriers::BaseController
  before_action :set_payment_transactions

  def index
    authorize!(PaymentTransaction, to: :index?)

    @q = @payment_transactions.includes(:shipment, broker_carrier: :carrier).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'due_on desc' if @q.sorts.blank?
    @pagy, @payment_transactions = pagy(@q.result)

    stale?(@broker_carrier, @payment_transactions)
  end

  private

  def set_payment_transactions = @payment_transactions = authorized_scope(@broker_carrier.payment_transactions)
end
