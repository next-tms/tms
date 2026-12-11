class Broker::PaymentsController < Broker::BrokerController
  before_action :authenticate_user!
  before_action :set_payment, only: %i[edit pay show update]
  before_action :set_payments, only: %i[due paid]

  def due
    authorize!(Payment, to: :index?)

    @q = @payments.due.includes(required_includes).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'due_on asc' if @q.sorts.blank?
    @pagy, @payments = pagy(@q.result(distinct: true))

    stale?(@payments)
  end

  def paid
    authorize!(Payment, to: :index?)

    @q = @payments.paid.includes(required_includes).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'paid_on desc' if @q.sorts.blank?
    @pagy, @payments = pagy(@q.result(distinct: true))

    stale?(@payments)
  end

  def edit
    authorize!(@payment, to: :manage?)

    stale?(@payment, @payment.payment_transactions)
  end

  def update
    authorize!(@payment, to: :manage?)

    unless @payment.update(payment_params)
      flash[:error] = t('.failure')
      render(:edit, status: :unprocessable_content)
      return
    end

    redirect_to([:broker, @payment])
  end

  def pay
    authorize!(@payment, to: :manage?)

    @banks = Bank.order(:name)
    @payment_methods = PaymentMethod.order(:name)
    selected_bank = @payment.bank || @banks.first

    @selected_payment_method = selected_bank.applicable_payment_method
    @bank_payment_method_ids = @banks.map { |bank| bank.applicable_payment_method.id }.join

    stale?(@payment, @banks, @payment_methods)
  end

  def show
    authorize!(@payment, to: :view?)

    @q = @payment.payment_transactions.includes(:shipment).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'due_on desc' if @q.sorts.blank?

    @pagy, @payment_transactions = pagy(@q.result)

    stale?(@payment, @payment_transactions)
  end

  def new
    @payment = Payment.new

    authorize!(@payment, to: :manage?)

    stale?
  end

  def create
    broker_carrier = BrokerCarrier.find(params[:broker_carrier_id])
    cutoff_date = params[:cutoff_date]
    payment_transactions = broker_carrier.payment_transactions.where(payment: nil).where(due_on: ..cutoff_date.to_date)

    @payment = Payment.new(broker_carrier:, due_on: cutoff_date, payment_transactions:)

    authorize!(@payment, to: :manage?)

    unless @payment.save
      render(:new, status: :unprocessable_content)
      return
    end

    flash[:success] = "Successfully Created new Payment for #{broker_carrier.broker_customer_specific_name}"
    redirect_to([:broker, @payment])
  end

  def due_payment_transactions
    authorize!(Payment, to: :manage?)

    @broker_carrier = BrokerCarrier.find(params[:broker_carrier_id])
    @cutoff_date = params[:cutoff_date].to_date
    @payment_transactions = @broker_carrier.payment_transactions.where(payment: nil).where(due_on: ..@cutoff_date)
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_payment
    @payment = Payment.find(params[:id])
  end

  def set_payments = @payments = authorized_scope(Payment.all)

  # Never trust parameters from the scary internet, only allow the white list through.
  def payment_params
    params.expect(
      payment: [
        :id,
        :approved_by_id,
        :bank_id,
        :broker_carrier_id,
        :due_on,
        :method_reference,
        :paid_on,
        :payment_method_id,
        {
          payment_transactions_attributes: [%i[
            _destroy
            id
            additional_charge
            balance
            invoice
            notes
            paid
            pro
            shipment_load_id
          ]]
        }
      ]
    )
  end

  def required_includes
    [
      :broker_carrier,
      :payment_transactions,
      { broker_carrier: %i[broker_customer carrier] }
    ]
  end
end
