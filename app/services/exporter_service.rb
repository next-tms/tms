class ExporterService
  CSV_FORMULA_PREFIXES = ['=', '+', '-', '@', "\t", "\r"].freeze

  attr_reader :authorizable, :catalog, :columns, :records

  delegate :record_class, to: :catalog
  delegate :to_yaml, to: :data

  def initialize(records, authorizable:, columns: nil, headers: {})
    raise ArgumentError, 'authorizable cannot be blank' if authorizable.blank?

    @authorizable = authorizable
    @headers = headers.transform_keys(&:to_s)
    @catalog = ExportColumns.new(records.respond_to?(:klass) ? records.klass : records.first.class, authorizable)
    @columns = (columns&.map(&:to_s) || catalog.default).uniq.select { |column| catalog.column?(column) }
    @records = export_records(records)
  end

  def cache_key = "#{records.cache_key}/#{authorizable.cache_key_with_version}/#{Digest::MD5.hexdigest([columns, headers].to_json)}"
  def cache_key_with_version = "#{cache_key}-#{cache_version}"
  def cache_version = Digest::MD5.hexdigest([versions, ordered_ids, time_zone_setting&.cache_key_with_version].to_json)

  def data
    records.map do |record|
      columns.each_with_object({}) do |column, row|
        association, attribute = ExportColumns.split(column)
        target = ExportColumns.path(association).reduce(row) { |hash, name| hash[name] ||= {} }

        target[attribute] = value_for(record, column)
      end
    end
  end

  def headers = columns.map { |column| @headers[column] || catalog.header(column) }
  def rows = records.map { |record| columns.map { |column| value_for(record, column) } }

  def updated_at
    return unless timestamped?

    ([authorizable.updated_at, time_zone_setting&.updated_at] + versions.map(&:second)).compact.max
  end

  def to_csv
    CSV.generate(force_quotes: true) do |csv|
      csv << headers
      rows.each { |row| csv << row.map { |value| csv_value(value) } }
    end
  end

  def to_json(*) = data.to_json(*)

  private

  def association_paths(preload, prefix = [])
    case preload
    when Array then preload.flat_map { |nested| association_paths(nested, prefix) }
    when Hash then preload.flat_map { |name, nested| [prefix + [name]] + association_paths(nested, prefix + [name]) }
    else [prefix + [preload]]
    end
  end

  def csv_value(value) = value.is_a?(String) && value.start_with?(*CSV_FORMULA_PREFIXES) ? "'#{value}" : value

  def export_records(records)
    return records unless records.respond_to?(:preload)

    scoped = records.eager_loading? ? records.unscope(:preload) : records.unscope(:includes, :preload)
    preloads.any? ? scoped.preload(*preloads) : scoped
  end

  def format_enum(value, attribute, model)
    I18n.t("activerecord.enums.#{model.model_name.i18n_key}.#{attribute.pluralize}.#{value}", default: value.to_s.humanize)
  end

  def format_phone(value) = PhonyRails.normalize_number(value, default_country_code: 'US')

  def format_value(value, attribute, model)
    return value if value.blank?
    return format_phone(value) if attribute.include?('phone')
    return format_enum(value, attribute, model) if model.defined_enums.key?(attribute)

    value.try(:format).presence || value
  end

  def link_digest(root, primary_key)
    root_key = "#{root.quoted_table_name}.#{root.primary_key}"
    "MD5(STRING_AGG(#{root_key}::text || ':' || #{primary_key}::text, ',' ORDER BY #{root_key}, #{primary_key}))"
  end

  def ordered_ids
    return [] if unloaded_records.order_values.empty?

    @ordered_ids ||= unloaded_records.distinct(false).pluck(record_class.primary_key)
  end

  def preloads = @preloads ||= catalog.preloads(columns)

  def timestamped?
    version_models.all? { |model| model.column_names.include?('updated_at') } &&
      unloaded_records.joins_values.none? &&
      unloaded_records.left_outer_joins_values.none?
  end

  def time_zone_setting
    return @time_zone_setting if defined?(@time_zone_setting)

    @time_zone_setting = Setting.find_by(key: 'time_zone_name')
  end

  def unloaded_records
    @unloaded_records ||= begin
      unloaded = records.unscope(:eager_load, :includes, :preload)
      records.eager_loading? ? unloaded.left_joins(*records.eager_load_values, *records.includes_values) : unloaded
    end
  end

  def value_for(record, column)
    association, attribute = ExportColumns.split(column)
    target = ExportColumns.path(association).reduce(record) { |owner, name| owner&.public_send(name) }

    format_value(target&.authorized_attribute!(attribute, authorizable), attribute, catalog.model(association))
  end

  def version(relation, model, root = nil)
    table = model.quoted_table_name
    primary_key = "#{table}.#{model.primary_key}"
    timestamped = model.column_names.include?('updated_at')
    selects = ["COUNT(#{primary_key})", timestamped ? "MAX(#{table}.updated_at)" : 'NULL']
    selects << "MD5(STRING_AGG(#{table}::text, ',' ORDER BY #{primary_key}))" unless timestamped
    selects << link_digest(root, primary_key) if root

    relation.pick(*selects.map { |select| Arel.sql(select) }) || [0, nil]
  end

  def version_models = [record_class] + version_paths.map { |path| catalog.model(path.join('.')) }
  def version_paths = association_paths(preloads).uniq

  def versions
    @versions ||= begin
      unordered = unloaded_records.limit_value ? unloaded_records.distinct(false) : unloaded_records.unscope(:order)
      record_ids = unordered.select(record_class.primary_key)

      exported = record_class.unscoped.where(record_class.primary_key => record_ids)

      [version(exported, record_class)] + version_paths.map do |path|
        joins = path.reverse.reduce { |nested, name| { name => nested } }

        version(exported.joins(joins), catalog.model(path.join('.')), record_class)
      end
    end
  end
end
