class DiscussionTopic < ApplicationRecord
  class << self
    def comments = Comment.where(discussion_topic: all)
    def subscriptions = Subscription.where(record: all)
  end

  belongs_to :discussion
  belongs_to :topic, inverse_of: :discussion_topic, polymorphic: true

  delegate :discussable_topic_description, :eligible_discussable_contacts, to: :topic

  enum :contact_scope, { broker: 'broker', carrier: 'carrier', customer: 'customer', any: 'any' }

  has_many :comments, dependent: :destroy
  has_many :subscriptions, as: :record, dependent: :destroy

  has_many :contacts, through: :subscriptions

  validates :contact_scope, presence: true

  def subscribers
    contacts = Contact
               .where(id: eligible_discussable_contacts.select(:id))
               .or(Contact.where(id: comments.select(:contact_id)))
               .or(Contact.where(id: subscriptions.active.select(:contact_id)))
               .active
               .where
               .not(id: subscriptions.canceled.select(:contact_id))
    any? ? contacts : contacts.public_send(contact_scope)
  end
end
