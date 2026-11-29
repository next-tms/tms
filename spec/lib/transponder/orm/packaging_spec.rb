require 'rails_helper'

RSpec.describe(Transponder::ORM::Packaging) do
  let(:container) { described_class.find('container_20ft') }
  let(:pallet) { described_class.find('pallet') }

  describe '.all' do
    it { expect(described_class.all.size).to(eq(18)) }
    it { expect(described_class.all).to(equal(described_class.all)) }
    it { expect(described_class.where(pallet?: true).pluck(:code)).to(eq(['crate', 'drum', 'pallet', 'tote'])) }

    context 'when the collection is older than MEMO_EXPIRES_IN' do
      let!(:collection) { described_class.all }

      before { Timecop.travel(described_class::MEMO_EXPIRES_IN.from_now + 1.second) }
      after { Timecop.return }

      it { expect(described_class.all).not_to(equal(collection)) }
    end

    context 'when Transponder returns errors' do
      before { stub_transponder_packagings({ 'errors' => [{ 'message' => 'Boom' }] }) }

      it { expect { described_class.all }.to(raise_error(GraphQL::Client::Error, 'Boom')) }
    end
  end

  describe '.find_by' do
    it { expect(described_class.find_by(code: 'pallet')).to(eq(pallet)) }
    it { expect(described_class.find_by(code: 'carton')).to(be_nil) }
  end

  describe '.primary_key' do
    it { expect(described_class.primary_key).to(eq(:code)) }
  end

  describe '#cache_version' do
    it { expect(pallet.cache_version).to(eq('pallet')) }
  end

  describe '#name' do
    it { expect(container.name).to(eq(I18n.t('packagings.container_20ft.one'))) }
    it { expect(pallet.name(count: 2)).to(eq(I18n.t('packagings.pallet.other'))) }

    context 'when the locale has a translation' do
      around { |example| I18n.with_locale(:es) { example.run } }

      it { expect(pallet.name).to(eq(I18n.t('packagings.pallet.one', locale: :es))) }
    end

    context 'when the code has no translation' do
      let(:skid) { described_class.new(code: 'skid_box') }

      it { expect(skid.name).to(eq('skid box')) }
    end
  end

  describe '#pallet?' do
    it { expect(container.pallet?).to(be(false)) }
    it { expect(pallet.pallet?).to(be(true)) }
  end
end
