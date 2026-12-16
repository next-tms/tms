require 'rails_helper'

RSpec.describe(HasAPI::ErrorParser) do
  describe '.call' do
    subject { described_class.call(rate) }

    let(:rate) { build(:rate, api_errors:) }

    context 'with an API_ERROR code and a carrier message' do
      let(:api_errors) { [{ 'extensions' => { 'code' => 'API_ERROR' }, 'message' => 'There are missing or invalid credentials' }] }

      it { is_expected.to(eq(['There are missing or invalid credentials'])) }
    end

    context 'with an API_ERROR code and a GraphQL::ExecutionError message' do
      let(:api_errors) { [{ 'extensions' => { 'code' => 'API_ERROR' }, 'message' => 'GraphQL::ExecutionError' }] }

      it { is_expected.to(eq([described_class::FALLBACK_API_ERROR_CODE_MESSAGES[:api_error]])) }
    end

    context 'with an API_ERROR code and no message' do
      let(:api_errors) { [{ 'extensions' => { 'code' => 'API_ERROR' } }] }

      it { is_expected.to(eq([described_class::FALLBACK_API_ERROR_CODE_MESSAGES[:api_error]])) }
    end

    context 'with an INVALID_CREDENTIALS_ERROR code' do
      let(:api_errors) { [{ 'extensions' => { 'code' => 'INVALID_CREDENTIALS_ERROR' }, 'message' => 'Bad password' }] }

      it { is_expected.to(eq([described_class::ENFORCED_API_ERROR_CODE_MESSAGES[:invalid_credentials_error]])) }
    end

    context 'without a code' do
      let(:api_errors) { [{ 'message' => 'Invalid zip code' }] }

      it { is_expected.to(eq(['Invalid ZIP Code'])) }
    end
  end
end
