require 'rails_helper'

RSpec.describe(TitleCase) do
  describe '.call' do
    it { expect(described_class.call('1855 HORMEL DR')).to(eq('1855 Hormel Dr')) }
    it { expect(described_class.call("D'ANGELO WAY")).to(eq("D'Angelo Way")) }
    it { expect(described_class.call('apollo way')).to(eq('Apollo Way')) }
    it { expect(described_class.call('MCCALL ST')).to(eq('McCall St')) }
    it { expect(described_class.call('MCPHERSON AVE')).to(eq('McPherson Ave')) }
    it { expect(described_class.call("JOE'S PIZZA")).to(eq("Joe's Pizza")) }
    it { expect(described_class.call("O'NEIL ST")).to(eq("O'Neil St")) }
    it { expect(described_class.call('SOUTH ST')).to(eq('South St')) }
    it { expect(described_class.call('WINSTON-SALEM')).to(eq('Winston-Salem')) }

    context 'with an acronym inside a word' do
      ActiveSupport::Inflector.inflections.acronyms.each_value do |acronym|
        it { expect(described_class.call("X#{acronym.upcase}X")).to(eq("X#{acronym.downcase}x")) }
      end
    end
  end
end
