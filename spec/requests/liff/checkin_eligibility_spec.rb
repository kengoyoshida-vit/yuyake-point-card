require "rails_helper"

# Only today's published event accepts check-ins, even when its URL is requested
# directly instead of going through the NFC tag resolver.
RSpec.describe "Liff checkin eligibility", type: :request do
  let(:visitor) { create(:visitor) }

  before do
    result = LineIdTokenVerifier::Result.new(success?: true, line_user_id: visitor.line_user_id, display_name: visitor.display_name)
    allow(LineIdTokenVerifier).to receive(:new).and_return(instance_double(LineIdTokenVerifier, call: result))
    post liff_session_path, params: { id_token: "dummy-token" }
  end

  {
    "a past event" => { held_on: -> { Date.current - 1 } },
    "a future event" => { held_on: -> { Date.current + 1 } },
    "a draft event" => { status: :draft },
    "a closed event" => { status: :closed }
  }.each do |label, attributes|
    context "with #{label}" do
      let(:event) { create(:event, attributes.transform_values { |v| v.respond_to?(:call) ? v.call : v }) }

      it "does not grant a stamp" do
        expect { post liff_event_checkin_path(event) }.not_to change(Stamp, :count)

        expect(response).to redirect_to(liff_mypage_path)
        expect(flash[:alert]).to eq("このイベントは現在チェックインできません")
      end

      it "does not show the check-in page" do
        get new_liff_event_checkin_path(event)

        expect(response).to redirect_to(liff_mypage_path)
      end
    end
  end
end
