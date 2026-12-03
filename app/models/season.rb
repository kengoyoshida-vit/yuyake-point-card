class Season < ApplicationRecord
  has_many :ranks, dependent: :restrict_with_error

  validates :name, presence: true
  validates :starts_on, :ends_on, presence: true
  validate :ends_on_not_before_starts_on
  validate :period_does_not_overlap

  scope :ordered, -> { order(:starts_on) }

  # The season whose period (inclusive) contains the given date, if any.
  def self.current(date = Date.current)
    where("starts_on <= ? AND ends_on >= ?", date, date).first
  end

  def self.past(date = Date.current)
    where("ends_on < ?", date).order(starts_on: :desc)
  end

  # Stamps whose event was held within this season's period.
  def stamps_for(visitor)
    visitor.stamps.joins(:event).where(events: { held_on: starts_on..ends_on })
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[id name starts_on ends_on created_at]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  private

  def ends_on_not_before_starts_on
    return if starts_on.blank? || ends_on.blank?

    errors.add(:ends_on, "は開始日以降にしてください") if ends_on < starts_on
  end

  def period_does_not_overlap
    return if starts_on.blank? || ends_on.blank?

    overlapping = self.class.where.not(id: id).where("starts_on <= ? AND ends_on >= ?", ends_on, starts_on)
    errors.add(:base, "他のシーズンと期間が重複しています") if overlapping.exists?
  end
end
