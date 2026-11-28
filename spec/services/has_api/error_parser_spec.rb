require 'rails_helper'

RSpec.describe(HasAPI::ErrorParser) do
  describe '.call' do
    subject { described_class.call(rate) }

    let(:rate) { build(:rate, api_errors: [{ 'message' => 'Invalid zip code' }]) }

    it { is_expected.to(eq(['Invalid ZIP Code'])) }
  end
end
