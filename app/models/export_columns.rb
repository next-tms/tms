class ExportColumns
  class << self
    def customer(record_class) = new(record_class, User.new(companyable: BrokerCustomer.new))
    def path(association) = association.to_s.split('.')

    def split(column)
      *path, attribute = column.to_s.split('.')
      [path.join('.').presence, attribute]
    end
  end

  MAX_DEPTH = 3

  attr_reader :authorizable, :record_class

  def initialize(record_class, authorizable)
    @authorizable = authorizable
    @record_class = record_class
  end

  def association?(association)
    path = self.class.path(association)
    return false if path.size > MAX_DEPTH

    path.reduce(record_class) do |owner, name|
      return false unless exportable_associations(owner).include?(name)

      owner.reflect_on_association(name).klass
    end

    true
  end

  def associations(association = nil)
    return [] if self.class.path(association).size >= MAX_DEPTH

    exportable_associations(model(association)).map { |name| [association, name].compact.join('.') }
  end

  def at(association = nil)
    model(association).exportable_attributes(authorizable).map { |attribute| [association, attribute].compact.join('.') }
  end

  def column?(column)
    association, attribute = self.class.split(column)
    association?(association) && model(association).exportable_attributes(authorizable).include?(attribute)
  end

  def customer?(column) = self.class.customer(record_class).column?(column)

  def default
    record_class.authorized_attributes(authorizable) + exportable_associations(record_class).flat_map do |association|
      model(association).authorized_attributes(authorizable).map { |attribute| "#{association}.#{attribute}" }
    end
  end

  def header(column)
    association, = self.class.split(column)
    return label(column) unless association

    "#{label(column)} (#{self.class.path(association).map(&:humanize).join(' › ')})"
  end

  def label(column)
    association, attribute = self.class.split(column)
    model(association).human_attribute_name(attribute)
  end

  def model(association = nil)
    self.class.path(association).reduce(record_class) { |owner, name| owner.reflect_on_association(name).klass }
  end

  def preloads(columns)
    columns.group_by { |column| self.class.split(column).first }.flat_map do |association, association_columns|
      model_preloads = model(association).exportable_preloads(association_columns.map { |column| self.class.split(column).last }).flatten
      next model_preloads unless association

      [self.class.path(association).reverse.reduce(model_preloads) { |nested, name| { name.to_sym => nested } }]
    end
  end

  private

  def exportable_associations(owner)
    owner.ransackable_associations(authorizable).select do |association|
      reflection = owner.reflect_on_association(association)
      !reflection.collection? && !reflection.polymorphic? && reflection.klass.try(:authorized_attributable?)
    end
  end
end
