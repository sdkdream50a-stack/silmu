# frozen_string_literal: true

require "test_helper"

# 1인 견적 수의계약 동일업체 체결제한(행정안전부 예규 제395호 제5장 제3절 2. 다., 2026. 11. 6. 시행) —
# 화면이 쓰는 POST /contract-methods/determine 응답에 누계 판정이 실리고, 누계를 모르면 확정하지 않는지 본다.
class ContractMethodSingleQuoteCumulativeApiTest < ActionDispatch::IntegrationTest
  PENDING = "개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요"

  def determine(params)
    post "/contract-methods/determine",
         params: { agency_scope: "LOCAL_GOVERNMENT", contract_type: "goods", counterparty_type: "GENERAL" }.merge(params),
         as: :json
    assert_response :success
    JSON.parse(response.body)
  end

  test "금액만 보내면 cumulative_limit 가 UNVERIFIED 이고 1인 견적을 확정하지 않는다" do
    r = determine(estimated_price: 10_000_000)
    limit = r.dig("decision", "cumulative_limit")
    assert_equal "UNVERIFIED", limit["status"]
    assert_equal %w[LOCAL_LEVEL PRIOR_COUNT PRIOR_AMOUNT], limit["missing_inputs"].map { |m| m["factor"] }
    assert_equal PENDING, r.dig("result", "method_detail")
  end

  test "누계를 함께 보내면 한도 판정이 응답에 실린다 — 기존 5회·1억9600만원 + 4,999,999원은 금액 초과" do
    r = determine(estimated_price: 4_999_999, local_level: "SIGUNGU", prior_count: "5", prior_amount: "196,000,000")
    limit = r.dig("decision", "cumulative_limit")
    assert_equal "EXCEEDS_LIMIT", limit["status"]
    assert_equal [ "AMOUNT" ], limit["exceeded"]
    assert_equal 5, limit["projected_count"]
    assert_equal 200_999_999, limit["projected_amount"]
    assert_equal "TWO_OR_MORE", r.dig("decision", "quotation", "requirement")
    assert_includes r["warnings"].map { |w| w["title"] }, "동일업체 1인 견적 수의계약 누계 한도 초과"
  end

  test "공립학교는 지방자치단체 한도를 쓰지 않고 교육부 기준 확인으로 응답한다" do
    r = determine(agency_scope: "PUBLIC_SCHOOL", estimated_price: 10_000_000, local_level: "SIGUNGU", prior_count: "9", prior_amount: "0")
    assert_equal "DELEGATED_TO_EDUCATION", r.dig("decision", "cumulative_limit", "status")
    assert_equal PENDING, r.dig("result", "method_detail")
  end

  test "추정가격 200만원 미만 물품은 적용 제외로 응답한다" do
    r = determine(estimated_price: 1_999_999)
    assert_equal "EXCLUDED", r.dig("decision", "cumulative_limit", "status")
  end
end
