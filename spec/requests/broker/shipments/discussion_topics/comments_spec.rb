require 'rails_helper'

RSpec.describe('Broker::Shipments::DiscussionTopics::Comments') do
  subject { response }

  let(:body) { 'Called the shipper' }
  let(:current_user) { create(:root_broker_user).tap { |user| user.add_role(:dispatch) } }
  let(:discussion_topic) { create(:problem, resolvable: shipment).discussion_topic }
  let(:path) { "/broker/shipments/#{shipment.load_id}/discussion-topics/#{discussion_topic.id}/comments" }
  let(:shipment) { create(:shipment) }

  before do
    create(:setting, key: 'mailing_address', value: create(:address))
    seed_settings
    sign_in(current_user)
    post(path, as: :turbo_stream, params: { comment: { body: } })
  end

  describe 'POST /broker/shipments/:shipment_load_id/discussion-topics/:discussion_topic_id/comments' do
    it { is_expected.to(have_http_status(:ok)) }
    it { expect(discussion_topic.comments.sole).to(have_attributes(body:, contact: current_user.contact)) }
    it { expect(response.body).to(include(%(action="prepend" target="#{ActionView::RecordIdentifier.dom_id(discussion_topic, :comments)}"))) }

    context 'when the comment is invalid' do
      let(:body) { '' }

      it { is_expected.to(have_http_status(:unprocessable_content)) }
      it { expect(discussion_topic.comments).to(be_empty) }
      it { expect(response.body).not_to(include('action="prepend"')) }
    end

    context 'when the discussion topic belongs to another shipment' do
      let(:discussion_topic) { create(:problem).discussion_topic }

      it { is_expected.to(have_http_status(:not_found)) }
    end

    context 'when the user cannot access the shipment' do
      let(:current_user) { create(:broker_user) }

      it { is_expected.to(have_http_status(:not_found)) }
    end
  end
end
