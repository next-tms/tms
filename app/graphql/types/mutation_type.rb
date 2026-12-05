module Types
  class MutationType < Types::BaseObject
    description 'GraphQL Mutations'

    field :create_address, mutation: Mutations::CreateAddress
    field :create_quote, mutation: Mutations::CreateQuote
    field :create_shipment, mutation: Mutations::CreateShipment
    field :fetch_rates, mutation: Mutations::FetchRates
    field :update_shipment, mutation: Mutations::UpdateShipment
  end
end
