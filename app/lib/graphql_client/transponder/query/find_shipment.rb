module GraphQLClient
  class Transponder::Query::FindShipment
    DETAILS = GraphQLClient::Transponder::Client.parse(<<-GRAPHQL)
        query(
          $carrier: CarrierInput!,
          $deliveredOn: ISO8601Date,
          $destination: LocationInput!,
          $origin: LocationInput!,
          $pickupOn: ISO8601Date,
          $references: ShipmentReferencesInput!,
          $weight: WeightInput
        ) {
          findShipment(
            carrier: $carrier,
            deliveredOn: $deliveredOn,
            destination: $destination,
            origin: $origin,
            pickupOn: $pickupOn,
            references: $references,
            weight: $weight
          ) {
            result {
              trackingNumber
            }
          }
        }
    GRAPHQL
  end
end
