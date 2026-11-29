require 'rails_helper'

RSpec.describe(Transponder::ORM::Event) do
  let(:delivered) { described_class.find('delivered') }

  describe '.all' do
    it { expect(described_class.all.size).to(eq(18)) }
    it { expect(described_class.all).to(equal(described_class.all)) }
    it { expect(described_class.pluck(:code)).to(include('delivered', 'pickup_scheduled')) }

    context 'when the collection is older than MEMO_EXPIRES_IN' do
      let!(:collection) { described_class.all }

      before { Timecop.travel(described_class::MEMO_EXPIRES_IN.from_now + 1.second) }
      after { Timecop.return }

      it { expect(described_class.all).not_to(equal(collection)) }
    end

    context 'when Transponder returns errors' do
      before { stub_transponder_events({ 'errors' => [{ 'message' => 'Boom' }] }) }

      it { expect { described_class.all }.to(raise_error(GraphQL::Client::Error, 'Boom')) }
    end
  end

  describe '.find_by' do
    it { expect(described_class.find_by(code: 'delivered')).to(eq(delivered)) }
    it { expect(described_class.find_by(code: 'DELIVERED')).to(be_nil) }
  end

  describe '.primary_key' do
    it { expect(described_class.primary_key).to(eq(:code)) }
  end

  describe '#cache_version' do
    it { expect(delivered.cache_version).to(eq('delivered')) }
  end

  describe '#name' do
    it { expect(delivered.name).to(eq(I18n.t('events.delivered'))) }

    context 'when the locale has a translation' do
      around { |example| I18n.with_locale(:es) { example.run } }

      it { expect(delivered.name).to(eq(I18n.t('events.delivered', locale: :es))) }
    end

    context 'when the code has no translation' do
      let(:event) { described_class.new(code: 'held_at_customs') }

      it { expect(event.name).to(eq('held at customs')) }
    end
  end
end
