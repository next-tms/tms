class ReplacePackagingsWithPackagingCodes < ActiveRecord::Migration[8.1]
  class Item < ActiveRecord::Base
    self.table_name = 'items'
  end

  class Packaging < ActiveRecord::Base
    self.table_name = 'packagings'
  end

  class UpchargeRule < ActiveRecord::Base
    self.table_name = 'upcharge_rules'
  end

  TMS_NAMES = {
    'container_20ft' => '20 ft container',
    'container_40ft' => '40 ft container',
    'container_53ft' => '53 ft container',
    'linear_ft' => 'linear ft',
    'vehicle' => 'vehicle'
  }.freeze
  FREIGHT_KIT_CODES = [
    'box',
    'bundle',
    'container',
    'crate',
    'cylinder',
    'drum',
    'luggage',
    'pail',
    'pallet',
    'piece',
    'roll',
    'tote',
    'truckload'
  ].freeze
  CODES = [*FREIGHT_KIT_CODES, *TMS_NAMES.keys].freeze

  def change
    add_column :items, :packaging_code, :string
    add_column :upcharge_rules, :packaging_code, :string

    change_column_null :upcharge_rules, :packaging_id, true

    reversible do |direction|
      direction.up { fill_packaging_codes }
      direction.down { fill_packaging_ids }
    end

    change_column_null :items, :packaging_code, false
    change_column_null :upcharge_rules, :packaging_code, false
    add_index :upcharge_rules, :packaging_code

    remove_column :items, :packaging_id, :integer
    remove_reference :upcharge_rules, :packaging, foreign_key: true, index: true

    drop_table :packagings do |t|
      t.string :freight_kit_type, index: true
      t.string :name, index: { unique: true }
    end
  end

  private

  def code(packaging)
    packaging_code = packaging.freight_kit_type.presence || TMS_NAMES.key(packaging.name)
    raise "Packaging #{packaging.id} #{packaging.name.inspect} has no packaging code" if CODES.exclude?(packaging_code)

    packaging_code
  end

  def fill_packaging_codes
    Packaging.all.to_h { |packaging| [packaging.id, code(packaging)] }.each do |packaging_id, packaging_code|
      Item.where(packaging_id:).update_all(packaging_code:)
      UpchargeRule.where(packaging_id:).update_all(packaging_code:)
    end
  end

  def fill_packaging_ids
    CODES.each do |packaging_code|
      freight_kit_type = packaging_code if FREIGHT_KIT_CODES.include?(packaging_code)
      packaging = Packaging.create!(freight_kit_type:, name: TMS_NAMES.fetch(packaging_code, packaging_code))

      Item.where(packaging_code:).update_all(packaging_id: packaging.id)
      UpchargeRule.where(packaging_code:).update_all(packaging_id: packaging.id)
    end
  end
end
