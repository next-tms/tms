class Subscription < ApplicationRecord
  class << self
    def find_or_initialize_by_token!(token) = find_or_initialize_by(TOKEN_ATTRIBUTES.zip(verifier.verify(token)).to_h)
    def verifier = Rails.application.message_verifier(:subscription)
  end

  TOKEN_ATTRIBUTES = %i[contact_id record_id record_type].freeze

  belongs_to :contact
  belongs_to :record, polymorphic: true

  has_one :user, through: :contact

  scope :active, -> { where(canceled_at: nil) }
  scope :canceled, -> { where.not(canceled_at: nil) }

  validates :contact_id, uniqueness: { scope: %i[record_id record_type] }

  def activate! = update!(canceled_at: nil)
  def cancel! = update!(canceled_at: Time.current)
  def token = self.class.verifier.generate(TOKEN_ATTRIBUTES.map { |attribute| public_send(attribute) })
end
