class Report::Preset
  class << self
    delegate :model_name, to: :Report

    def all = DEFINITIONS.keys.map { |key| new(key) }
    def find(key) = (new(key) if DEFINITIONS.key?(key))
    def policy_class = ReportPolicy
  end

  include Report::Runnable

  DEFINITIONS = {
    'customer-report' => {
      columns: [
        'load_id',
        'shipper_reference',
        'customer_reference',
        'bol',
        'carrier_name',
        'shipper_name',
        'shipper_address.city',
        'shipper_state',
        'shipper_address.zip_code',
        'receiver_name',
        'receiver_address.city',
        'receiver_state',
        'receiver_address.zip_code',
        'pickup_date',
        'delivery_date',
        'item_summaries',
        'average_density',
        'total_item_weight',
        'palletized_count',
        'loose_pieces_count',
        'total_charges',
        'freight_class_list',
        'accessorial_list',
        'status'
      ],
      filters: { 'status_in' => ['delivered'] }
    },
    'freight-report' => {
      columns: [
        'load_id',
        'shipper_address.zip_code',
        'receiver_address.zip_code',
        'item_description_list',
        'average_density',
        'total_item_weight',
        'palletized_count',
        'loose_pieces_count',
        'calculated_freight_class_list',
        'accessorial_list',
        'total_charges'
      ],
      filters: {}
    }
  }.freeze

  attr_reader :key

  delegate :model_name, to: :class

  def initialize(key)
    @key = key
  end

  def cache_key = "report/presets/#{key}/#{Digest::MD5.hexdigest([definition, description, headers, name].to_json)}"
  def columns = definition[:columns]
  def date_attribute = 'created_at'
  def description = translate(:description)
  def filters = definition[:filters]
  def from_days_ago = nil
  def headers = columns.index_with { |column| translate("headers.#{column}") }
  def name = translate(:name)
  def persisted? = true
  def preset? = true
  def record_type = 'Shipment'
  def to_days_ago = nil
  def to_model = self
  def to_param = key

  private

  def definition = DEFINITIONS.fetch(key)
  def translate(attribute) = I18n.t(attribute, scope: [:report_presets, key])
end
