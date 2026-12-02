class Discussion < ApplicationRecord
  belongs_to :subject, polymorphic: true

  has_many :discussion_topics, dependent: :destroy
  has_many :subscriptions, as: :record, dependent: :destroy

  has_many :comments, through: :discussion_topics

  def discussable_topic_description = I18n.t('discussions.description', model_name: subject.model_name.human, name: subject.to_param)
end
