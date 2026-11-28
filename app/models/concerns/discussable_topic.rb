module DiscussableTopic
  extend ActiveSupport::Concern

  included do
    has_one :discussion_topic, as: :topic, dependent: :destroy, inverse_of: :topic
    has_many :comments, through: :discussion_topic

    before_save :build_discussion_topic, if: -> { new_record? }
  end

  def build_discussion_topic(*)
    return self.discussion_topic = nil unless discussion.present? && build_discussable_topic?

    record = super

    record.contact_scope = contact_scope
    record.discussion = discussion

    self.discussion_topic = record
  end

  # @note Meant to be overridden in specific models
  def build_discussable_topic? = raise(NotImplementedError)
  def contact_scope = raise(NotImplementedError)
  def discussable? = discussion_topic.present?

  def eligible_discussable_contacts
    subscriptions = (discussion_topic&.discussion || discussion).subscriptions

    Contact.where(id: subscriptions.active.select(:contact_id))
  end
end
