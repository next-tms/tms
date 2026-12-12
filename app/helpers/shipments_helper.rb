module ShipmentsHelper
  TABLE_DATA = {
    broker_carrier: {
      display_name: 'Carrier',
      column_name: :broker_carrier_carrier_name,
      partial: 'broker/shipments/show_many_td_broker_carrier'
    },
    broker_customer: {
      class: 'd-none d-xxl-table-cell',
      display_name: 'Customer',
      column_name: :broker_customer_customer_name,
      partial: 'broker/shipments/show_many_td_broker_customer'
    },
    created_at: {
      display_name: 'Entered',
      column_name: :created_at,
      timezone_column: 'shipper_address',
      date_format: :time
    },
    delivered_at: {
      display_name: 'Delivered',
      column_name: :delivered_at,
      timezone_column: 'receiver_address',
      date_format: :short_date
    },
    delivery_appointment_at: {
      display_name: 'Apt',
      column_name: :delivery_appointment_at,
      fallback_column: :delivery_appointment_on,
      timezone_column: 'receiver_address',
      date_format: :short_date
    },
    pickup_driver_assigned_at: {
      display_name: 'Asgn',
      column_name: :pickup_driver_assigned_at,
      partial: 'broker/shipments/show_many_td_pickup_driver_assigned_at'
    },
    pickup_eta_at: {
      display_name: 'ETA',
      column_name: :pickup_eta_at
    },
    picked_up_at: {
      display_name: 'Pickup',
      column_name: :picked_up_at,
      timezone_column: 'shipper_address',
      date_format: :short_date
    },
    pickup_hours_end_at: {
      display_name: 'Closing',
      column_name: :pickup_hours_end_at
    },
    pickup_on: {
      display_name: 'Pickup By',
      column_name: :pickup_on,
      timezone_column: 'shipper_address',
      date_format: :short_date
    },
    pickup_confirmation: {
      display_name: 'Ref',
      column_name: :pickup_confirmation,
      partial: 'broker/shipments/show_many_td_pickup_confirmation'
    },
    pro: {
      column_name: :pro
    },
    promised_delivery_by: {
      display_name: 'Promised',
      column_name: :promised_delivery_by,
      timezone_column: 'receiver_address',
      date_format: :short_date
    },
    receiver: {
      display_name: 'Consignee',
      column_name: :receiver_address_name,
      association_name: :receiver_address,
      address: true
    },
    shipper: {
      display_name: 'Shipper',
      column_name: :shipper_address_name,
      association_name: :shipper_address,
      address: true
    },
    shipper_contact_name: {
      display_name: 'Contact',
      column_name: :shipper_contact_name
    },
    status: {
      display_name: 'Status',
      column_name: :status,
      partial: 'broker/shipments/show_many_td_status'
    },
    total_cost: {
      display_name: 'Cost',
      column_name: :total_cost,
      money: true
    },
    total_charges: {
      display_name: 'Charge',
      column_name: :total_charges,
      money: true
    },
    total_weight: {
      class: 'd-none d-xxl-table-cell',
      column_name: :total_weight,
      partial: 'broker/shipments/show_many_td_total_weight'
    }
  }.freeze

  PREPENDED_TABLE_DATA = [{ display_name: 'Load', column_name: :load_id, partial: 'broker/shipments/show_many_td_load_id' }].freeze

  APPENDED_TABLE_DATA = [{ display_name: 'Dispatcher', column_name: :dispatcher_full_name }].freeze

  def accessorial_options(broker_customer) = accessorial_options_by_broker_customer[broker_customer]

  def accessorial_options_by_broker_customer
    @accessorial_options_by_broker_customer ||= Hash.new do |options, broker_customer|
      options[broker_customer] = Accessorial.eligible(broker_customer:).catalog.map { |accessorial| [accessorial.name, accessorial.key] }
    end
  end

  def shipment_table_row_class(shipment)
    if action_name == 'pending_pickup' && shipment.pickup_on.present?
      current_shipper_time = Time.current.in_time_zone(shipment.shipper_address.time_zone.name).to_date

      if current_shipper_time > shipment.pickup_on
        'table-danger'
      elsif current_shipper_time < shipment.pickup_on
        'table-info'
      end
    elsif shipment.pending_departure?
      'table-danger'
    elsif shipment.late? ||
          shipment.canceled_at.present? ||
          shipment.dispatch_incomplete? ||
          (shipment.picked_up_at.present? && shipment.missing_delivery_eta_on?)
      'table-warning'
    end
  end

  def table_data_display_name(table_data) = table_data[:display_name] || Shipment.human_attribute_name(table_data[:column_name])

  def shipment_table_data(td_names, shipments)
    table_data = td_names.filter_map { |td_name| TABLE_DATA[td_name.to_sym] unless td_name == controller.controller_name.singularize }
    checked = table_data.select { |data| table_data_columns(data).any? }
    return PREPENDED_TABLE_DATA + table_data + APPENDED_TABLE_DATA if checked.empty?

    filled = Array.wrap(shipments.unscope(:limit, :offset, :order).pick(*checked.map { |data| table_data_filled(data) }))
    empty = checked.zip(filled).reject { |_data, present| present }.map(&:first)

    PREPENDED_TABLE_DATA + (table_data - empty) + APPENDED_TABLE_DATA
  end

  def table_data_columns(table_data) = Shipment.columns_hash.slice(*table_data.values_at(:column_name, :fallback_column).map(&:to_s)).values

  def table_data_filled(table_data)
    conditions = table_data_columns(table_data).map do |column|
      attribute = Shipment.arel_table[column.name]
      column.type.in?(%i[string text]) ? attribute.not_eq(nil).and(attribute.not_eq('')) : attribute.not_eq(nil)
    end

    Arel::Nodes::NamedFunction.new('BOOL_OR', [conditions.reduce(:or)])
  end

  def charges_confirmed_note(shipment)
    audit = shipment.audits.where('audited_changes @> ?', { 'charges_confirmed' => [false, true] }.to_json).first
    changed_by = audit.user

    safe_join(["Shipment Charges Confirmed by #{changed_by.full_name} at ", time(audit.created_at)])
  end

  def website_homepage_host
    homepage = Setting.website_homepage
    return if homepage.blank?

    URI.parse(homepage).host
  end

  def requires_charges_confirmed_note(shipment)
    requires_by = Setting.value!(:name) if Setting.requires_charges_confirmed_on_receivables
    requires_by = shipment.broker_customer.customer.name if shipment.broker_customer&.requires_charges_confirmed_on_receivables

    "Charges are required to be confirmed by #{requires_by} before sending Receivables to the Customer"
  end
end
