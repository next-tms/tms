module Discussable
  extend ActiveSupport::Concern

  included do
    has_one :discussion, as: :subject, dependent: :destroy

    has_many :discussion_topics, through: :discussion
    has_many :comments, through: :discussion_topics

    after_initialize :build_discussion, if: -> { new_record? && discussion.blank? }
    before_create :subscribe_eligible_contacts, if: :discussion
  end

  def discussable? = discussion.present?

  private

  def subscribe_eligible_contacts = eligible_discussable_contacts.active.each { |contact| discussion.subscriptions.build(contact:) }
end
