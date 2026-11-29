module Transponder
  module ORM
    class Packaging < ::ORM::Base
      class << self
        def all
          reset if @memo_expires_at&.past?

          @all ||= ::ORM::Collection.new(self, fetch.map { |attributes| new(**attributes) }).tap { @memo_expires_at = MEMO_EXPIRES_IN.from_now }
        end

        def primary_key = :code

        private

        def fetch
          Rails.cache.fetch("transponder@#{ORM.version}/packagings", expires_in: CACHE_EXPIRES_IN) do
            response = GraphQLClient::Transponder::Client.query(GraphQLClient::Transponder::Query::FetchPackagings::DETAILS)
            errors = response.original_hash['errors']
            raise GraphQL::Client::Error, errors.pluck('message').join(', ') if errors.present?

            response
              .original_hash
              .dig('data', 'fetchPackagings')
              .map { |packaging| packaging.transform_keys { |key| key.underscore.to_sym } }
          end
        end
      end

      CACHE_EXPIRES_IN = 1.day
      MEMO_EXPIRES_IN = 1.hour

      attr_reader :code

      def initialize(code:, pallet: false)
        super()

        @code = code
        @pallet = pallet
      end

      def cache_version = code
      def name(count: 1) = I18n.t(code, count:, default: code.humanize(capitalize: false), scope: :packagings)
      def pallet? = @pallet
    end
  end
end
