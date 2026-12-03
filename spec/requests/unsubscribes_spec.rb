require 'rails_helper'

RSpec.describe('Unsubscribes') do
  subject { response }

  let(:contact) { create(:contact) }
  let(:discussion_topic) { create(:problem, title: 'Missing pickup').discussion_topic }
  let(:subscription) { discussion_topic.subscriptions.find_by(contact:) }
  let(:token) { Subscription.new(contact:, record: discussion_topic).token }

  before do
    create(:setting, key: 'mailing_address', value: create(:address))
    seed_settings
  end

  describe 'GET /unsubscribe' do
    before { get('/unsubscribe', params: { token: }) }

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(response.body).to(include('Missing pickup')) }
    it { expect(subscription).to(be_nil) }

    context 'with a tampered token' do
      let(:token) { 'invalid' }

      it { is_expected.to(have_http_status(:not_found)) }
    end

    context 'with a shipment discussion token' do
      let(:shipment) { create(:shipment) }
      let(:token) { Subscription.new(contact:, record: shipment.discussion).token }

      it { is_expected.to(have_http_status(:ok)) }
      it { expect(response.body).to(include(shipment.discussion.discussable_topic_description)) }
    end
  end

  describe 'POST /unsubscribe' do
    before { post("/unsubscribe?token=#{CGI.escape(token)}", params: { 'List-Unsubscribe' => 'One-Click' }) }

    it { is_expected.to(have_http_status(:ok)) }
    it { expect(subscription.canceled_at).to(be_present) }
    it { expect(discussion_topic.subscribers).not_to(include(contact)) }

    context 'with a tampered token' do
      let(:token) { 'invalid' }

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end
end
