require "rails_helper"

RSpec.describe Season, type: :model do
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:starts_on) }
  it { is_expected.to validate_presence_of(:ends_on) }

  it "rejects an end date before the start date" do
    expect(build(:season, starts_on: Date.new(2026, 4, 2), ends_on: Date.new(2026, 4, 1))).not_to be_valid
  end

  it "rejects overlapping periods but allows adjacent ones" do
    create(:season, starts_on: Date.new(2026, 1, 1), ends_on: Date.new(2026, 3, 31))

    expect(build(:season, starts_on: Date.new(2026, 3, 31), ends_on: Date.new(2026, 6, 30))).not_to be_valid
    expect(build(:season, starts_on: Date.new(2026, 4, 1), ends_on: Date.new(2026, 6, 30))).to be_valid
  end

  describe ".current / .past" do
    it "finds the season containing the date on both boundaries" do
      q1 = create(:season, starts_on: Date.new(2026, 1, 1), ends_on: Date.new(2026, 3, 31))
      q2 = create(:season, starts_on: Date.new(2026, 4, 1), ends_on: Date.new(2026, 6, 30))

      expect(Season.current(Date.new(2026, 3, 31))).to eq(q1)
      expect(Season.current(Date.new(2026, 4, 1))).to eq(q2)
      expect(Season.current(Date.new(2026, 7, 1))).to be_nil
      expect(Season.past(Date.new(2026, 4, 1))).to eq([ q1 ])
    end
  end
end
