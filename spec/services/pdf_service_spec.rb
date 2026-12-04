require 'rails_helper'

RSpec.describe(PDFService) do
  describe '.convert' do
    subject(:pdf) { described_class.convert(['png', '1.png'], ['pdf', '2.pdf']) }

    let(:merged_in_order) { /name="merge".*filename="A_1\.png".*filename="B_2\.pdf"/m }
    let(:status) { 200 }
    let(:url) { "#{described_class.gotenberg_url}/forms/libreoffice/convert" }

    before { stub_request(:post, url).to_return(body: 'merged', status:) }

    it { is_expected.to(eq('merged')) }

    context 'when Gotenberg fails' do
      let(:status) { 500 }

      it { expect { pdf }.to(raise_error(Gotenberg::TransformError)) }
    end

    context 'when Gotenberg receives the files' do
      before { pdf }

      it { expect(WebMock).to(have_requested(:post, url).with { |request| request.body.match?(merged_in_order) }) }
    end
  end
end
