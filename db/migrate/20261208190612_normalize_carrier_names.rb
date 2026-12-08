class NormalizeCarrierNames < ActiveRecord::Migration[8.1]
  class Carrier < ActiveRecord::Base
    self.table_name = 'carriers'

    normalizes :legal_name, :name, with: ->(value) { value.tr("\u2018\u2019\u201C\u201D", %q(''"")).squish }
  end

  def down
    remove_index :carriers, 'lower(name)', name: 'index_carriers_on_lower_name'
    add_index :carriers, :name, unique: true
  end

  def up
    Carrier.find_each do |carrier|
      carrier.normalize_attribute(:legal_name)
      carrier.normalize_attribute(:name)
      carrier.save!(touch: false) if carrier.changed?
    end

    remove_index :carriers, :name, unique: true
    add_index :carriers, 'lower(name)', name: 'index_carriers_on_lower_name', unique: true
  end
end
