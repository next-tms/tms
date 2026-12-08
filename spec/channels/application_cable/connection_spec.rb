require 'rails_helper'

RSpec.describe(ApplicationCable::Connection) do
  let(:user) { create(:broker_user) }
  let(:warden) { instance_double(Warden::Proxy) }

  context 'when signed in' do
    before do
      allow(warden).to(receive(:user).and_return(user))
      connect(env: { 'warden' => warden })
    end

    it { expect(connection.current_user).to(eq(user)) }
  end

  context 'when signed out' do
    before { allow(warden).to(receive(:user).and_return(nil)) }

    it { expect { connect(env: { 'warden' => warden }) }.to(have_rejected_connection) }
  end

  context 'when the session timed out' do
    before { allow(warden).to(receive(:user).and_throw(:warden, { message: :timeout, scope: :user })) }

    it { expect { connect(env: { 'warden' => warden }) }.to(have_rejected_connection) }
  end
end
