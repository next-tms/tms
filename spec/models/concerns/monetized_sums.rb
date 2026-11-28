require 'rails_helper'

shared_examples_for 'monetized sums' do |*attributes|
  let(:factory) { described_class.model_name.singular.to_sym }

  attributes.each do |attribute|
    describe ".sum_#{attribute.to_s.pluralize}" do
      subject { described_class.order(:id).public_send(sum) }

      let(:sum) { :"sum_#{attribute.to_s.pluralize}" }

      it { is_expected.to(eq(Money.zero)) }

      context 'with records in one currency' do
        before do
          create(factory, attribute => Money.new(1_000, 'CAD'))
          create(factory, attribute => Money.new(250, 'CAD'))
        end

        it { is_expected.to(eq(Money.new(1_250, 'CAD'))) }
        it { expect(described_class.all.load.public_send(sum)).to(eq(Money.new(1_250, 'CAD'))) }
      end

      context 'with records in different currencies' do
        before do
          create(factory, attribute => Money.new(1_000, 'CAD'))
          create(factory, attribute => Money.new(250, 'USD'))
        end

        it { expect { described_class.public_send(sum) }.to(raise_error(Money::Bank::UnknownRate)) }
      end

      context 'when scoped' do
        subject { described_class.where(id: record.id).public_send(sum) }

        let(:record) { create(factory, attribute => Money.new(1_000)) }

        before { create(factory, attribute => Money.new(250)) }

        it { is_expected.to(eq(Money.new(1_000))) }
      end
    end
  end
end
