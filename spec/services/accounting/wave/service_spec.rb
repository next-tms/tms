require 'rails_helper'

RSpec.describe Accounting::Wave::Service do
  subject(:service) { integration.service }

  let(:integration) { build(:integration, :wave, credentials:) }
  let(:credentials) { {} }
  let(:redirect_uri) { 'https://app.example.com/oauth-callback' }

  describe '#authorize_url' do
    subject(:url) { service.authorize_url(redirect_uri:, state: 'nonce') }

    let(:query) { Rack::Utils.parse_query(URI(url).query) }

    it { is_expected.to start_with('https://api.waveapps.com/oauth2/authorize/') }

    it do
      expect(query).to include('redirect_uri' => redirect_uri, 'response_type' => 'code', 'scope' => described_class::SCOPE,
                               'state' => 'nonce')
    end
  end

  describe '#connect!' do
    subject(:connect) { service.connect!(code: 'auth-code', realm_id: nil, redirect_uri:) }

    let(:integration) { create(:integration, :wave) }

    before do
      stub_request(:post, 'https://api.waveapps.com/oauth2/token/')
        .to_return(status: 200, headers: { 'Content-Type' => 'application/json' }, body: {
          access_token: 'access',
          refresh_token: 'refresh', token_type: 'bearer'
        }.to_json)

      stub_wave('businesses')

      connect
    end

    it do
      expect(integration.reload.credentials.symbolize_keys).to include(access_token: 'access', business_id: 'business-1',
                                                                       refresh_token: 'refresh')
    end

    it { expect(WebMock).to have_requested(:post, described_class::GRAPHQL_URL).with(headers: { 'Authorization' => 'Bearer access' }) }
  end

  describe '#connect_with_token!' do
    subject(:connect) { service.connect_with_token!(access_token: 'full-access') }

    let(:integration) { create(:integration, :wave) }

    before do
      stub_wave('businesses')

      connect
    end

    it { expect(integration.reload.credentials.symbolize_keys).to eq(access_token: 'full-access', business_id: 'business-1') }
    it { expect(WebMock).to have_requested(:post, described_class::GRAPHQL_URL).with(headers: { 'Authorization' => 'Bearer full-access' }) }
  end

  describe '#connected?' do
    context 'with an access token' do
      let(:credentials) { { access_token: 'access' } }

      it { is_expected.to be_connected }
    end

    context 'without an access token' do
      it { is_expected.not_to be_connected }
    end
  end

  describe '#graphql' do
    subject(:graphql) { service.graphql('query { businesses { edges { node { id } } } }') }

    let(:access_token_expires_at) { 1.hour.from_now.to_i }
    let(:credentials) { { access_token: 'access', access_token_expires_at:, business_id: 'business-1', refresh_token: } }
    let(:integration) { create(:integration, :wave, credentials:) }
    let(:refresh_token) { 'refresh' }
    let(:stale_fixture) { 'businesses' }

    before do
      stub_request(:post, 'https://api.waveapps.com/oauth2/token/')
        .to_return(status: 200, headers: { 'Content-Type' => 'application/json' }, body: {
          access_token: 'refreshed',
          expires_in: 7200,
          token_type: 'bearer'
        }.to_json)

      stub_request(:post, described_class::GRAPHQL_URL)
        .with(headers: { 'Authorization' => 'Bearer access' })
        .to_return(status: 200, headers: { 'Content-Type' => 'application/json' }, body: file_fixture("wave/#{stale_fixture}.json").read)

      stub_request(:post, described_class::GRAPHQL_URL)
        .with(headers: { 'Authorization' => 'Bearer refreshed' })
        .to_return(status: 200, headers: { 'Content-Type' => 'application/json' }, body: file_fixture('wave/businesses.json').read)
    end

    context 'with a current access token' do
      before { graphql }

      it { is_expected.to eq('businesses' => { 'edges' => [{ 'node' => { 'id' => 'business-1' } }] }) }
      it { expect(WebMock).not_to have_requested(:post, 'https://api.waveapps.com/oauth2/token/') }
    end

    context 'with an expired access token' do
      let(:access_token_expires_at) { 1.hour.ago.to_i }

      before { graphql }

      it { expect(integration.reload.credentials.symbolize_keys).to include(access_token: 'refreshed', refresh_token: 'refresh') }
      it { expect(integration.reload.credentials['access_token_expires_at']).to be > 1.hour.from_now.to_i }

      it do
        expect(WebMock).not_to have_requested(:post, described_class::GRAPHQL_URL).with(headers: { 'Authorization' => 'Bearer access' })
      end
    end

    context 'with an access token Wave rejects' do
      let(:stale_fixture) { 'unauthenticated' }

      before { graphql }

      it { is_expected.to eq('businesses' => { 'edges' => [{ 'node' => { 'id' => 'business-1' } }] }) }
      it { expect(WebMock).to have_requested(:post, 'https://api.waveapps.com/oauth2/token/').once }
    end

    context 'with an access token Wave rejects and no refresh token' do
      let(:refresh_token) { nil }
      let(:stale_fixture) { 'unauthenticated' }

      it { expect { graphql }.to raise_error(described_class::Unauthenticated, 'Invalid request, authentication expired.') }
    end

    context 'when another process already refreshed the access token' do
      let(:stale_fixture) { 'unauthenticated' }

      before do
        allow(integration).to receive(:with_lock).and_wrap_original do |method, &block|
          integration.update!(credentials: credentials.merge(access_token: 'refreshed'))
          method.call(&block)
        end

        graphql
      end

      it { expect(WebMock).not_to have_requested(:post, 'https://api.waveapps.com/oauth2/token/') }
    end
  end

  describe '#perform_authenticated_request' do
    subject(:request) { service.perform_authenticated_request(&:token) }

    let(:access_token_expires_at) { 1.hour.ago.to_i }
    let(:credentials) { { access_token: 'access', access_token_expires_at:, business_id: 'business-1', refresh_token: 'refresh' } }
    let(:integration) { create(:integration, :wave, credentials:) }

    before do
      stub_request(:post, 'https://api.waveapps.com/oauth2/token/')
        .to_return(status: 200, headers: { 'Content-Type' => 'application/json' }, body: {
          access_token: 'refreshed',
          expires_in: 7200,
          token_type: 'bearer'
        }.to_json)
    end

    context 'with an expired access token' do
      it { is_expected.to eq('refreshed') }
    end

    context 'without an expiry time' do
      let(:access_token_expires_at) { nil }

      it { is_expected.to eq('access') }
    end
  end

  describe '#validate_credentials' do
    let(:credentials) { { access_token: 'access' } }

    before { integration.validate }

    it { expect(integration.errors[:credentials]).to include('is missing business_id') }
  end
end
