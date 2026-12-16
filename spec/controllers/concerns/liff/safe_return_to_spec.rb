require "rails_helper"

RSpec.describe Liff::SafeReturnTo do
  subject(:host) { Class.new { include Liff::SafeReturnTo }.new }

  def safe_return_to(value)
    host.send(:safe_return_to, value)
  end

  it "allows paths under /liff/" do
    expect(safe_return_to("/liff/mypage")).to eq("/liff/mypage")
    expect(safe_return_to("/liff/events/1/checkin/new")).to eq("/liff/events/1/checkin/new")
  end

  it "rejects non-string params instead of raising" do
    expect(safe_return_to([ "/liff/mypage" ])).to be_nil
    expect(safe_return_to({ "a" => "/liff/mypage" })).to be_nil
  end

  [
    nil,
    "",
    "https://evil.example.com/liff/mypage",
    "//evil.example.com/liff/",
    "/admin",
    "/liffx/mypage",
    "liff/mypage",
    " /liff/mypage",
    "javascript:alert(1)"
  ].each do |value|
    it "rejects #{value.inspect}" do
      expect(safe_return_to(value)).to be_nil
    end
  end
end
