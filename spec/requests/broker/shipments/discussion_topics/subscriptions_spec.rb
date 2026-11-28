require 'rails_helper'

RSpec.describe('Broker::Shipments::DiscussionTopics::Subscriptions') do
  subject { response }

  let(:current_user) { create(:root_broker_user).tap { |user| user.add_role(:dispatch) } }
  let(:discussion_topic) { create(:problem, resolvable: shipment).discussion_topic }
  let(:path) { "/broker/shipments/#{shipment.load_id}/discussion-topics/#{discussion_topic.id}/subscription" }
  let(:shipment) { create(:shipment) }
  let(:subscription) { discussion_topic.subscriptions.find_by(contact: current_user.contact) }

  before do
    create(:setting, key: 'mailing_address', value: create(:address))
    seed_settings
    sign_in(current_user)
  end

  describe 'POST /broker/shipments/:shipment_load_id/discussion-topics/:discussion_topic_id/subscription' do
    before do
      discussion_topic.subscriptions.create!(canceled_at: Time.current, contact: current_user.contact)
      post(path)
    end

    it { is_expected.to(redirect_to("/broker/shipments/#{shipment.load_id}/discussion")) }
    it { expect(subscription.canceled_at).to(be_nil) }
    it { expect(discussion_topic.subscribers).to(include(current_user.contact)) }

    context 'when the user cannot access the shipment' do
      let(:current_user) { create(:broker_user) }

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end

  describe 'DELETE /broker/shipments/:shipment_load_id/discussion-topics/:discussion_topic_id/subscription' do
    before { delete(path) }

    it { is_expected.to(redirect_to("/broker/shipments/#{shipment.load_id}/discussion")) }
    it { expect(subscription.canceled_at).to(be_present) }
    it { expect(discussion_topic.subscribers).not_to(include(current_user.contact)) }
  end
end
