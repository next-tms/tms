module TransponderService
  class FetchDocument
    class << self
      def call(shipment, document_type)
        new(shipment, document_type).call
      end
    end

    DOCUMENT_TYPES = %i[bol pod].freeze

    attr_reader :document_type, :shipment

    def initialize(shipment, document_type)
      if DOCUMENT_TYPES.exclude?(document_type)
        message = "document_type must be one of #{DOCUMENT_TYPES.join(', ')}"
        raise ArgumentError, message
      end

      raise ArgumentError, 'shipment must be a Shipment' unless shipment.is_a?(Shipment)

      @document_type = document_type
      @shipment = shipment
    end

    # @return [Boolean]
    def call
      return false if shipment.pro.blank? || attachment.attached?

      response = TransponderService.query(:fetch_document, shipment.broker_carrier, shipment, document_type:)

      parts = response.dig(:document, :parts)

      return false if parts.blank?

      attach_document(parts)
      deliver_mail_to_contacts

      shipment.problematic!

      true
    end

    private

    def attachment
      @attachment ||= shipment.public_send("carrier_#{document_type}")
    end

    def attach_document(parts)
      content_type = parts.one? ? parts.first[:content_type] : 'application/pdf'
      data = parts.one? ? Base64.decode64(parts.first[:data_base64]) : PDFService.convert(*files(parts))
      blob = ActiveStorage::Blob.create_and_upload!(content_type:, filename: filename(content_type), io: StringIO.new(data))

      attachment.attach(blob)
    end

    def deliver_mail_to_contacts
      type = case document_type
             when :bol then :carrier_bol
             when :pod then :carrier_pod
             end

      contacts = Contact.where(id: shipment.broker_customer.document_preferences.where(kind: type.to_s).pluck(:contact_id))
      contacts.find_each do |contact|
        user = contact.user

        if user
          DocumentNotifier.with(from_user: nil, to_contact: contact, shipment:, document_type: type).deliver(user)

          next
        end

        ContactMailer.public_send(type, from_user: nil, to_contact: contact, shipment:).deliver_later
      end
    end

    def extension(content_type) = Mime::Type.lookup(content_type).symbol
    def filename(content_type) = "#{[shipment.load_id, document_type.to_s.upcase, '(Carrier)'].join(' ')}.#{extension(content_type)}"

    def files(parts)
      parts.map.with_index(1) { |part, index| [Base64.decode64(part[:data_base64]), "#{index}.#{extension(part[:content_type])}"] }
    end
  end
end
