module MonetizedSums
  extend ActiveSupport::Concern

  class_methods do
    def monetize(*fields, **options)
      super
      fields.each { |field| define_monetized_sum(field, options[:as] || field.to_s.delete_suffix('_cents')) }
    end

    private

    def define_monetized_sum(field, attribute)
      define_singleton_method(:"sum_#{attribute.to_s.pluralize}") do
        records = monetized_sum_records
        next records.reject(&:marked_for_destruction?).filter_map(&attribute.to_sym).reduce(:+) || Money.zero if records

        sums = unscope(:order).group(:"#{attribute}_currency").sum(field)
        sums.map { |currency, cents| Money.new(cents, currency) }.reduce(:+) || Money.zero
      end
    end

    def monetized_sum_records
      return current_scope.records if current_scope&.loaded?
      return unless current_scope.respond_to?(:proxy_association)

      association = current_scope.proxy_association
      return unless association.loaded? || association.target.any?(&:changed_for_autosave?)

      association.load_target if unscoped { association.scope.to_sql } == current_scope.to_sql
    end
  end
end
