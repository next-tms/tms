require 'rails_helper'

RSpec.describe(Discussion) do
  describe '#discussable_topic_description' do
    subject { shipment.discussion.discussable_topic_description }

    let(:shipment) { create(:shipment) }

    it { is_expected.to(eq("#{Shipment.model_name.human} #{shipment.load_id}")) }
  end

  describe 'relationships' do
    it { is_expected.to(belong_to(:subject)) }
    it { is_expected.to(have_many(:discussion_topics).dependent(:destroy)) }
  end
end
