require "rails_helper"

RSpec.describe Rank, type: :model do
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:min_stamps) }
  it { is_expected.to validate_numericality_of(:min_stamps).is_greater_than_or_equal_to(0) }

  describe ".for_stamp_count" do
    it "returns the highest rank whose threshold is at or below the given count" do
      season = create(:season)
      bronze = create(:rank, season: season, min_stamps: 0)
      silver = create(:rank, season: season, min_stamps: 5)
      gold = create(:rank, season: season, min_stamps: 10)

      expect(Rank.for_stamp_count(0)).to eq(bronze)
      expect(Rank.for_stamp_count(7)).to eq(silver)
      expect(Rank.for_stamp_count(10)).to eq(gold)
      expect(Rank.for_stamp_count(999)).to eq(gold)
    end

    it "returns nil when no rank threshold is met" do
      create(:rank, min_stamps: 5)
      expect(Rank.for_stamp_count(0)).to be_nil
    end
  end

  describe "uniqueness of min_stamps" do
    it "is scoped to the season" do
      season = create(:season)
      create(:rank, season: season, min_stamps: 3)

      expect(build(:rank, season: season, min_stamps: 3)).not_to be_valid
      expect(build(:rank, season: create(:season, starts_on: Date.current.next_year.beginning_of_year, ends_on: Date.current.next_year.end_of_year), min_stamps: 3)).to be_valid
    end
  end
end
