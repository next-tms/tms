module ExportsHelper
  def export_column_label(export_columns, column, mark_internal: false)
    label = export_columns.label(column)
    return label if !mark_internal || export_columns.customer?(column)

    safe_join([label, ' ', tag.span('Internal', class: 'badge text-bg-warning')])
  end

  def export_columns_frame_id(record_class, association)
    ['export-columns', record_class.model_name.param_key, association.parameterize].join('-')
  end

  def query_hidden_fields(query, namespace = nil)
    safe_join(
      query.to_query(namespace).split('&').map do |pair|
        name, value = pair.split('=', 2).map { |part| CGI.unescape(part.to_s) }
        hidden_field_tag(name, value, id: nil)
      end
    )
  end
end
