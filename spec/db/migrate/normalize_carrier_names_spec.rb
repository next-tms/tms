require 'rails_helper'
require Rails.root.join('db/migrate/20261208190612_normalize_carrier_names')

RSpec.describe(NormalizeCarrierNames) do
  let(:carrier) { carrier_table.find(create(:carrier).id) }
  let(:carrier_table) { Class.new(ApplicationRecord) { self.table_name = 'carriers' } }
  let(:connection) { ActiveRecord::Base.connection }
  let(:migration) { described_class.new }

  before { ActiveRecord::Migration.suppress_messages { migration.down } }

  describe '#down' do
    it { expect(connection.index_exists?(:carriers, :name, unique: true)).to(be(true)) }
    it { expect(connection.index_name_exists?(:carriers, 'index_carriers_on_lower_name')).to(be(false)) }
  end

  describe '#up' do
    let(:other_carrier) { carrier_table.find(create(:carrier).id) }

    before do
      carrier.update!(legal_name: " Danny\u2019s  Trucking Corp ", name: "Danny\u2019s  Trucking Corp", updated_at: 1.day.ago)
      ActiveRecord::Migration.suppress_messages { migration.up }
    end

    it { expect(carrier.reload).to(have_attributes(legal_name: "Danny's Trucking Corp", name: "Danny's Trucking Corp")) }
    it { expect(carrier.reload.updated_at).to(be < 1.hour.ago) }
    it { expect(connection.index_exists?(:carriers, :name, unique: true)).to(be(false)) }
    it { expect(connection.index_name_exists?(:carriers, 'index_carriers_on_lower_name')).to(be(true)) }
    it { expect { other_carrier.update!(name: carrier.reload.name.upcase) }.to(raise_error(ActiveRecord::RecordNotUnique)) }
  end
end
