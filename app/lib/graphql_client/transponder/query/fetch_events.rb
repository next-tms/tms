module GraphQLClient
  class Transponder::Query::FetchEvents
    DETAILS = GraphQLClient::Transponder::Client.parse(<<-GRAPHQL)
        query {
          fetchEvents {
            code
          }
        }
    GRAPHQL
  end
end
