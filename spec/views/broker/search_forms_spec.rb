require 'rails_helper'

RSpec.describe('broker search forms') do
  subject { rendered }

  let(:user) { create(:broker_user) }

  {
    'broker/carriers/broker_carriers' => [BrokerCarrier, '/broker/carriers/1/accounts'],
    'broker/broker_customers' => [BrokerCustomer, '/broker/customers'],
    'broker/receivables' => [Receivable, '/broker/receivables'],
    'broker/shipments' => [Shipment, '/broker/shipments']
  }.each do |path, (model, url)|
    describe "#{path}/_search_form" do
      before do
        without_partial_double_verification do
          allow(view).to(receive_messages(allowed_to?: true, current_user: user, export_filters: {}, export_record_class: model,
                                          exportable?: true))
        end

        controller.request.path_parameters.merge!(action: 'index', carrier_id: '1', controller: path)
        render(partial: "#{path}/search_form", locals: { q: model.ransack({}, auth_object: user) })
      end

      it { is_expected.to(include('Filter', 'Export CSV', 'Export YAML')) }
      it { is_expected.to(include("action=\"#{url}.csv\"", "formaction=\"#{url}.yaml\"")) }
    end
  end
end
