require 'rails_helper'

RSpec.describe('broker/carriers/_form') do
  subject { rendered }

  let(:carrier) { Carrier.new }

  before do
    assign(:carrier, carrier)
    assign(:transponder_carriers, Transponder::ORM::Carrier.order(:name))
    render(partial: 'broker/carriers/form')
  end

  it { is_expected.to(have_field('carrier[name]')) }
  it { is_expected.to(have_select('carrier[transponder_id]', options: ['', 'Saia', 'TQL'])) }
  it { is_expected.not_to(have_field('broker_carrier[account]')) }

  context 'when the carrier is invalid' do
    let(:carrier) { Carrier.new.tap(&:validate) }

    it { is_expected.to(have_css('.invalid-feedback')) }
    it { is_expected.not_to(have_css('.alert')) }
  end
end
