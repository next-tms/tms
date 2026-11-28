require 'rails_helper'

RSpec.describe(PDFService::Renderer) do
  describe '#html' do
    subject { I18n.with_locale(:es) { described_class.new('shipments/documents_bol') }.html }

    let(:controller) { instance_double(ApplicationController) }

    before do
      allow(ApplicationController).to(receive(:new).and_return(controller))
      allow(controller).to(receive(:render_to_string) { I18n.locale.to_s })
    end

    it { is_expected.to(eq('en')) }
  end
end
