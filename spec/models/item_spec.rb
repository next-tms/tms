require 'rails_helper'

RSpec.describe(Item) do
  subject(:item) { build(:item, declared_freight_class: 70, h: 12, l: 12, packaging_code:, quantity: 1, w: 12, weight: 50) }

  let(:packaging_code) { 'pallet' }

  describe '#calculated_freight_class' do
    it { expect(item.calculated_freight_class).to(eq(60)) }

    context 'when the item is light for its size' do
      before { item.assign_attributes(h: 24, l: 24, w: 24, weight: 4) }

      it { expect(item.calculated_freight_class).to(eq(400)) }
    end

    context 'when a dimension is missing' do
      before { item.l = nil }

      it { expect(item.calculated_freight_class).to(be_nil) }
    end
  end

  describe '#declared_freight_class' do
    it { expect(item.declared_freight_class).to(eq(70)) }

    context 'when it is blank' do
      before { item.declared_freight_class = nil }

      it { expect(item.declared_freight_class).to(be_nil) }
    end
  end

  describe '#density' do
    it { expect(item.density(rounded: false)).to(eq(50.0)) }

    context 'when a dimension is missing' do
      before { item.h = nil }

      it { expect(item.density(rounded: false)).to(be_nil) }
    end

    context 'when a dimension is zero' do
      before { item.h = 0 }

      it { expect(item.density(rounded: true)).to(be_nil) }
    end

    context 'when rounded' do
      before { item.weight = 51 }

      it { expect(item.density(rounded: true)).to(eq(51)) }
    end
  end

  describe '#measured_h' do
    it { expect(item.measured_h).to(eq(Measured::Length.new(12, :in))) }

    context 'without a height' do
      before { item.h = nil }

      it { expect(item.measured_h).to(be_nil) }
    end
  end

  describe '#measured_h=' do
    before { item.measured_h = Measured::Length.new(100, :cm) }

    it { expect(item.h).to(eq(40)) }
  end

  describe '#measured_l' do
    it { expect(item.measured_l).to(eq(Measured::Length.new(12, :in))) }
  end

  describe '#measured_l=' do
    before { item.measured_l = Measured::Length.new(1, :m) }

    it { expect(item.l).to(eq(40)) }
  end

  describe '#measured_w' do
    it { expect(item.measured_w).to(eq(Measured::Length.new(12, :in))) }
  end

  describe '#measured_w=' do
    before { item.measured_w = Measured::Length.new(2, :ft) }

    it { expect(item.w).to(eq(24)) }

    context 'with nil' do
      before { item.measured_w = nil }

      it { expect(item.w).to(be_nil) }
    end
  end

  describe '#measured_weight' do
    it { expect(item.measured_weight).to(eq(Measured::Weight.new(50, :lb))) }
  end

  describe '#measured_weight=' do
    before { item.measured_weight = Measured::Weight.new(100, :kg) }

    it { expect(item.weight).to(eq(221)) }
  end

  describe '#packaging' do
    it { expect(item.packaging).to(eq(Transponder::ORM::Packaging.find('pallet'))) }
  end

  describe '#pallet?' do
    it { expect(item.pallet?).to(be(true)) }

    context 'when the packaging is loose' do
      let(:packaging_code) { 'box' }

      it { expect(item.pallet?).to(be(false)) }
    end
  end

  describe '#quantity_with_packaging' do
    subject { item.quantity_with_packaging }

    it { is_expected.to(eq('1 pallet')) }

    context 'when the quantity is more than one' do
      let(:item) { build(:item, packaging_code:, quantity: 3) }

      it { is_expected.to(eq('3 pallets')) }
    end
  end

  describe '#summary' do
    subject { item.summary }

    let(:h) { 40 }
    let(:item) { build(:item, declared_freight_class: 70, desc: 'Candy Canes', h:, l: 48, packaging_code:, quantity: 2, w: 40) }

    it { is_expected.to(eq('2 pallets Candy Canes 48x40x40 Class 70')) }

    context 'when a dimension is missing' do
      let(:h) { nil }

      it { is_expected.to(eq('2 pallets Candy Canes <Unspecified Dimensions> Class 70')) }
    end

    context 'when packaging is missing' do
      let(:packaging_code) { nil }

      it { is_expected.to(eq('2 Candy Canes 48x40x40 Class 70')) }
    end
  end

  describe 'validations' do
    it { is_expected.to(allow_values(nil, '', '12345', '1234-5').for(:nmfc)) }
    it { is_expected.not_to(allow_value('123').for(:nmfc).with_message('is not in the correct format')) }
    it { is_expected.to(validate_numericality_of(:h).allow_nil.only_integer.is_greater_than(0)) }
    it { is_expected.to(validate_numericality_of(:l).allow_nil.only_integer.is_greater_than(0)) }
    it { is_expected.to(validate_numericality_of(:w).allow_nil.only_integer.is_greater_than(0)) }
    it { is_expected.to(validate_presence_of(:packaging_code)) }

    context 'with an unknown packaging code' do
      let(:packaging_code) { 'carton' }

      it { is_expected.not_to(be_valid) }
    end
  end
end
