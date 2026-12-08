class Broker::CarriersController < Broker::BrokerController
  before_action :authenticate_user!
  before_action -> { authorize!(current_user, to: :show?, with: BrokerPolicy) }
  before_action :set_carrier, only: %i[show]
  before_action :set_transponder_carriers, only: %i[create new]

  def create
    @carrier = Carrier.new(carrier_params)

    unless @carrier.save
      render(:new, status: :unprocessable_content)
      return
    end

    redirect_to([:new, :broker, @carrier, :broker_carrier])
  end

  def index
    @q = Carrier.includes(:broker_carriers).ransack(params[:q], auth_object: current_user)
    @q.sorts = 'name asc' if @q.sorts.blank?
    @pagy, @carriers = pagy(@q.result)
  end

  def new = @carrier = Carrier.new
  def show = @broker_carriers = @carrier.broker_carriers.includes(broker_customer: :customer)

  private

  def carrier_params = params.expect(carrier: %i[name transponder_id])
  def set_carrier = @carrier = Carrier.find(params.expect(:id))

  def set_transponder_carriers
    added_ids = Carrier.where.not(transponder_id: nil).pluck(:transponder_id)
    @transponder_carriers = Transponder::ORM::Carrier.order(:name).reject { |transponder_carrier| added_ids.include?(transponder_carrier.id) }
  end
end
