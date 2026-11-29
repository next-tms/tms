module GraphQLClient
  class Transponder::Query::FetchPackagings
    DETAILS = GraphQLClient::Transponder::Client.parse(<<-GRAPHQL)
        query {
          fetchPackagings {
            code
            pallet
          }
        }
    GRAPHQL
  end
end
