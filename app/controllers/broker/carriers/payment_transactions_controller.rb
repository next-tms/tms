class Broker::Carriers::PaymentTransactionsController < Broker::Carriers::BaseController
  before_action :set_payment_transactions

  def index
    authorize!(PaymentTransaction, to: :index?)

    @q = @payment_transactions.includes(:shipment, broker_carrier: :carrier).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'due_on desc' if @q.sorts.blank?
    @pagy, @payment_transactions = pagy(@q.result)

    stale?(@carrier, @payment_transactions)
  end

  private

  def set_payment_transactions = @payment_transactions = authorized_scope(@carrier.payment_transactions)
end
