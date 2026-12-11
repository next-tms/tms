class Broker::PaymentTransactionsController < Broker::BrokerController
  before_action :authenticate_user!
  before_action :set_payment_transaction, only: %i[destroy edit show update]
  before_action :set_payment_transactions, only: %i[due index paid]

  def due
    authorize!(PaymentTransaction, to: :index?)

    @q = @payment_transactions.due.includes(required_includes).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'due_on asc' if @q.sorts.blank?
    @pagy, @payment_transactions = pagy(@q.result(distinct: true))

    stale?(@payment_transactions)
  end

  def destroy
    authorize!(@payment_transaction, to: :manage?)

    @payment_transaction.destroy
    redirect_to(broker_payments_path)
  end

  def edit
    authorize!(@payment_transaction, to: :manage?)

    stale?(@payment_transaction)
  end

  def import
    @payment_transaction = PaymentTransaction.new

    authorize!(@payment_transaction, to: :manage?)

    stale?
  end

  def import_sample_csv
    authorize!(PaymentTransaction, to: :manage?)

    now = DateTime.current.in_time_zone(Setting.time_zone).to_date
    due = now + 2.weeks

    csv = <<~CSV
      pro,load,balance,date,due
      123-456,12345,128.14,#{now},#{due}
    CSV

    send_data(csv, disposition: 'attachment', type: 'text/csv', filename: 'Sample Statement.csv')
  end

  def index
    authorize!(PaymentTransaction, to: :index?)

    @payment_transactions = @payment_transactions.unpaid.order(:due_on)

    stale?(@payment_transactions)
  end

  def new
    @payment_transaction = PaymentTransaction.new

    authorize!(@payment_transaction, to: :manage?)

    stale?
  end

  def create
    @payment_transaction = PaymentTransaction.new(payment_transaction_params.except(:csv))

    authorize!(@payment_transaction, to: :manage?)

    if payment_transaction_params[:csv].present?
      csv = payment_transaction_params[:csv].read.gsub(', ', ',')
      service = ProcessPaymentTransactionCsvService.new(csv:, broker_carrier: @payment_transaction.broker_carrier, current_user:).call

      flash[service.status] = service.message
      return render(:import, status: :unprocessable_content) if service.status == :error

      redirect_to([:due, :broker, PaymentTransaction])
      return
    end

    unless @payment_transaction.save
      render(:new, status: :unprocessable_content)
      return
    end

    redirect_to([:broker, @payment_transaction])
  end

  def paid
    authorize!(PaymentTransaction, to: :index?)

    @q = @payment_transactions.paid.includes(required_includes).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'paid_on desc' if @q.sorts.blank?
    @pagy, @payment_transactions = pagy(@q.result(distinct: true))

    stale?(@payment_transactions)
  end

  def show
    authorize!(@payment_transaction, to: :view?)

    begin
      @payment_transaction.update_from_accounting_bill if @payment_transaction.accounting_bill_id.present?
    rescue StandardError => e
      Sentry.capture_exception(e)
    end

    # TODO: Remove this requirement from view
    @q = PaymentTransaction.where(id: @payment_transaction.id).includes(:shipment).ransack({}, auth_object: current_user)

    stale?(@payment_transaction)
  end

  def update
    authorize!(@payment_transaction, to: :manage?)

    unless @payment_transaction.update(payment_transaction_params)
      flash[:error] = t('.failure')
      render(:edit, status: :unprocessable_content)
      return
    end

    redirect_to([:broker, @payment_transaction])
  end

  private

  def required_includes
    [
      :broker_carrier,
      :shipment,
      { broker_carrier: %i[broker_customer carrier] }
    ]
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_payment_transaction
    @payment_transaction = PaymentTransaction.find(params[:id])
  end

  def set_payment_transactions = @payment_transactions = authorized_scope(PaymentTransaction.all)

  # Never trust parameters from the scary internet, only allow the white list through.
  def payment_transaction_params
    params.expect(
      payment_transaction: %i[
        id
        additional_charge
        approved_by_id
        balance
        broker_carrier_id
        csv
        due_on
        notes
        paid
        pro
        shipment_load_id
      ]
    )
  end
end
