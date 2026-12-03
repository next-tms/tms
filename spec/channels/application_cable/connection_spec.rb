require 'rails_helper'

RSpec.describe(ApplicationCable::Connection) do
  let(:user) { create(:broker_user) }

  context 'when signed in' do
    before { connect(env: { 'warden' => instance_double(Warden::Proxy, user:) }) }

    it { expect(connection.current_user).to(eq(user)) }
  end

  context 'when signed out' do
    it { expect { connect(env: { 'warden' => instance_double(Warden::Proxy, user: nil) }) }.to(have_rejected_connection) }
  end
end
