module Transponder
  module ORM
    class Event < ::ORM::Base
      class << self
        def all
          reset if @memo_expires_at&.past?

          @all ||= ::ORM::Collection.new(self, fetch.map { |attributes| new(**attributes) }).tap { @memo_expires_at = MEMO_EXPIRES_IN.from_now }
        end

        def primary_key = :code

        private

        def fetch
          Rails.cache.fetch("transponder@#{ORM.version}/events", expires_in: CACHE_EXPIRES_IN) do
            response = GraphQLClient::Transponder::Client.query(GraphQLClient::Transponder::Query::FetchEvents::DETAILS)
            errors = response.original_hash['errors']
            raise GraphQL::Client::Error, errors.pluck('message').join(', ') if errors.present?

            response.original_hash.dig('data', 'fetchEvents').map { |event| { code: event['code'].downcase } }
          end
        end
      end

      CACHE_EXPIRES_IN = 1.day
      MEMO_EXPIRES_IN = 1.hour

      attr_reader :code

      def initialize(code:)
        super()

        @code = code
      end

      def cache_version = code
      def name = I18n.t(code, default: code.humanize(capitalize: false), scope: :events)
    end
  end
end
