# frozen_string_literal: true

require "test_helper"

# 1인 견적 수의계약 체결제한 — 행정안전부 예규 제395호 제5장 제3절 2. 다. (2026-11-06 시행)
#
# 이 스위트가 지키는 것:
#   · 동일업체 누계를 모르면 1인 견적을 확정하지 않는다 (금액만 넣은 입력 → «누적 확인 필요»)
#   · 경계값은 원문 그대로 — 500만원 "미만"은 건수 제외, 200만원 "미만" 공사·물품·용역은 적용 제외, 한도는 "이하"
#   · 교육청·공립학교에는 지방자치단체 한도를 대입하지 않는다 (교육부 장관이 정함, 미확인)
#   · 수의계약 사유(제25조) 판정은 바꾸지 않고 견적 요건(1인/2인)만 다시 본다
class ContractDecision::SingleQuoteCumulativeLimitTest < ActiveSupport::TestCase
  E = ContractDecision::PrivateContractEvaluator
  L = ContractDecision::SingleQuoteCumulativeLimit

  def call(**kw)
    E.call(**{ agency_scope: "LOCAL_GOVERNMENT", contract_type: "goods", counterparty_type: "GENERAL" }.merge(kw))
  end

  def limit(r) = r.cumulative_limit

  # ── NORMAL: 금액만 넣으면 결론을 미룬다 ─────────────────────────
  test "NORMAL: 금액만 입력 — 1인 견적을 확정하지 않고 «개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요»" do
    r = call(estimated_price: 10_000_000)
    assert_equal "POSSIBLE", r.state, "수의계약 사유(제25조) 판정은 그대로"
    assert_equal "SINGLE_ALLOWED", r.quotation.requirement
    assert_equal "개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요", r.quotation.label
    assert_equal "UNVERIFIED", limit(r)[:status]
    assert_equal %w[LOCAL_LEVEL PRIOR_COUNT PRIOR_AMOUNT], limit(r)[:missing_inputs].map { |m| m[:factor] }
    assert_includes limit(r)[:headline], "5회·2억원"
    assert_includes limit(r)[:headline], "7회·3억원"
  end

  test "NORMAL: 결정기 화면 경로 — 서류·부제·경고도 확정으로 적지 않는다" do
    res = ContractMethodService.determine(contract_type: "goods", estimated_price: 10_000_000,
                                          agency_scope: "LOCAL_GOVERNMENT", counterparty_type: "GENERAL")
    assert_equal "개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요", res[:result][:method_detail]
    refute_includes res[:result][:documents], "견적서(1인 견적 가능)"
    refute_includes res[:result][:documents], "견적서(2인이상)"
    assert_includes res[:result][:documents], "견적서(1인 견적은 동일업체 누계 확인 후)"
    assert_includes res[:warnings].map { |w| w[:title] }, "동일업체 1인 견적 누계 확인 필요"
    refute res[:tips].any? { |t| t.include?("연속 3회") }, "근거 없는 «연속 3회» 안내는 지운다"
    assert res[:tips].any? { |t| t.include?("예규 제395호 제5장 제3절 2. 다.") }
  end

  # ── 건수 산입 경계: 추정가격 500만원 미만은 건수 제외 ─────────────
  test "LOWER_BOUND: 4,999,999원은 건수에 넣지 않는다 — 기존 5회여도 한도 이내" do
    r = call(estimated_price: 4_999_999, local_level: "SIGUNGU", prior_count: 5, prior_amount: 0)
    assert_equal false, limit(r)[:counts_toward_count]
    assert_equal 5, limit(r)[:projected_count]
    assert_equal "WITHIN_LIMIT", limit(r)[:status]
    assert_equal "SINGLE_ALLOWED", r.quotation.requirement
  end

  test "UPPER_BOUND: 정확히 5,000,000원은 건수에 넣는다 — 기존 5회면 6회로 초과" do
    r = call(estimated_price: 5_000_000, local_level: "SIGUNGU", prior_count: 5, prior_amount: 0)
    assert_equal true, limit(r)[:counts_toward_count]
    assert_equal 6, limit(r)[:projected_count]
    assert_equal "EXCEEDS_LIMIT", limit(r)[:status]
    assert_equal [ "COUNT" ], limit(r)[:exceeded]
  end

  # ── 적용 제외 경계: 200만원 미만 공사 / 시행규칙 제33조(200만원 미만 물품·용역) ──
  test "LOWER_BOUND: 공사 1,999,999원은 적용 제외" do
    r = call(contract_type: "construction_general", estimated_price: 1_999_999)
    assert_equal "EXCLUDED", limit(r)[:status]
    assert_includes limit(r)[:headline], "추정가격 200만원 미만인 공사 계약"
    refute_equal L::PENDING_LABEL, r.quotation.label, "적용 제외면 1인 견적 안내를 미루지 않는다"
  end

  test "UPPER_BOUND: 공사 정확히 2,000,000원은 적용 대상 — 누계 확인 필요" do
    r = call(contract_type: "construction_general", estimated_price: 2_000_000)
    assert_equal "UNVERIFIED", limit(r)[:status]
    assert_equal L::PENDING_LABEL, r.quotation.label
  end

  test "EDGE: 물품 1,999,999원은 시행규칙 제33조로 적용 제외, 2,000,000원은 적용 대상" do
    assert_equal "EXCLUDED", limit(call(estimated_price: 1_999_999))[:status]
    assert_includes limit(call(estimated_price: 1_999_999))[:headline], "제33조"
    assert_equal "UNVERIFIED", limit(call(contract_type: "service", estimated_price: 2_000_000))[:status]
  end

  # ── 지시서 핵심 회귀: 기존 5회·1억9600만원 + 4,999,999원 ──────────
  test "EXCEPTION: 기존 5회·196,000,000원에 4,999,999원 — 건수는 그대로 5회지만 금액 한도 초과" do
    r = call(estimated_price: 4_999_999, local_level: "SIGUNGU", prior_count: 5, prior_amount: 196_000_000)
    assert_equal "EXCEEDS_LIMIT", limit(r)[:status]
    assert_equal [ "AMOUNT" ], limit(r)[:exceeded]
    assert_equal 5, limit(r)[:projected_count]
    assert_equal 200_999_999, limit(r)[:projected_amount]
    assert_equal "TWO_OR_MORE", r.quotation.requirement
    assert_includes r.quotation.label, "누계 한도를 넘습니다"
    assert_equal "POSSIBLE", r.state, "제25조 수의계약 사유는 남는다 — 바뀌는 것은 견적 요건"

    res = ContractMethodService.determine(contract_type: "goods", estimated_price: 4_999_999,
                                          agency_scope: "LOCAL_GOVERNMENT", counterparty_type: "GENERAL",
                                          local_level: "SIGUNGU", prior_count: "5", prior_amount: "196,000,000")
    refute_includes res[:result][:documents], "견적서(1인 견적 가능)"
    assert_includes res[:warnings].map { |w| w[:title] }, "동일업체 1인 견적 수의계약 누계 한도 초과"
  end

  test "UPPER_BOUND: 누계가 정확히 2억원·5회면 한도 이내 («이하»)" do
    r = call(estimated_price: 5_000_000, local_level: "SIGUNGU", prior_count: 4, prior_amount: 195_000_000)
    assert_equal 5, limit(r)[:projected_count]
    assert_equal 200_000_000, limit(r)[:projected_amount]
    assert_equal "WITHIN_LIMIT", limit(r)[:status]
    assert_includes r.quotation.label, "한도 이내"
  end

  test "EDGE: 시·도(7회·3억)와 시·군·구(5회·2억)는 한도가 다르다" do
    args = { estimated_price: 10_000_000, prior_count: 6, prior_amount: 250_000_000 }
    sigungu = call(**args, local_level: "SIGUNGU")
    sido = call(**args, local_level: "SIDO")
    assert_equal "EXCEEDS_LIMIT", limit(sigungu)[:status]
    assert_equal %w[COUNT AMOUNT], limit(sigungu)[:exceeded]
    assert_equal "WITHIN_LIMIT", limit(sido)[:status]
  end

  test "UPPER_BOUND: 시·도는 7회·3억원까지 한도 이내, 8회 또는 3억원+1원이면 초과" do
    within = call(estimated_price: 5_000_000, local_level: "SIDO", prior_count: 6, prior_amount: 295_000_000)
    assert_equal [ 7, 300_000_000 ], [ limit(within)[:projected_count], limit(within)[:projected_amount] ]
    assert_equal "WITHIN_LIMIT", limit(within)[:status]

    count_over = call(estimated_price: 5_000_000, local_level: "SIDO", prior_count: 7, prior_amount: 0)
    assert_equal 8, limit(count_over)[:projected_count]
    assert_equal [ "COUNT" ], limit(count_over)[:exceeded]

    amount_over = call(estimated_price: 5_000_000, local_level: "SIDO", prior_count: 0, prior_amount: 295_000_001)
    assert_equal 300_000_001, limit(amount_over)[:projected_amount]
    assert_equal [ "AMOUNT" ], limit(amount_over)[:exceeded]
    assert_equal "TWO_OR_MORE", amount_over.quotation.requirement
  end

  # ── 원문 미명시: 추정가격 vs 계약금액 — 한도 이내/금액 초과 결론에 함께 적는다 ──
  test "NORMAL: 한도 이내·금액 초과 결론에는 «추정가격으로 더함 · 예규 미명시» 단서를 붙인다" do
    within = call(estimated_price: 5_000_000, local_level: "SIGUNGU", prior_count: 1, prior_amount: 1_000_000)
    assert_includes limit(within)[:headline], "추정가격으로 더했습니다"
    assert_includes limit(within)[:headline], "추정가격·계약금액 중 무엇으로 셀지 정하지 않았"
    amount_over = call(estimated_price: 4_999_999, local_level: "SIGUNGU", prior_count: 5, prior_amount: 196_000_000)
    assert_includes limit(amount_over)[:headline], "추정가격으로 더했습니다"
    count_over = call(estimated_price: 5_000_000, local_level: "SIGUNGU", prior_count: 5, prior_amount: 0)
    refute_includes limit(count_over)[:headline], "추정가격으로 더했습니다", "건수만 넘으면 금액 기준과 무관"
  end

  test "NORMAL: 한도 초과 시 «2인 이상 견적으로 바꾸라»고 지시하지 않고, 그 계약의 누계 포함 여부가 미명시임을 알린다" do
    r = call(estimated_price: 5_000_000, local_level: "SIGUNGU", prior_count: 5, prior_amount: 0)
    actions = limit(r)[:next_actions].join("\n")
    assert_includes actions, "계약심의위원회 심의"
    assert_includes actions, "2인 이상 견적으로 맺은 계약을 이 누계에 넣는지는 예규에 적혀 있지 않습니다"
    refute_match(/바꾸세요|진행하세요/, actions)
    notes = limit(r)[:notes].join("\n")
    assert_includes notes, "적용 제외 계약(시행규칙 제33조 해당 등)을 누계에 넣는지 예규에 적혀 있지 않습니다"
    refute_includes notes, "신용카드", "시행규칙 제33조 각 호를 원문 확인 없이 나열하지 않는다"
  end

  # ── 적용 범위: 금액 외 사유(시행령 제30조제1항제1호)의 1인 견적에는 걸지 않는다 ──
  test "EDGE: 시행령 제30조제1항제1호(금액 외 사유) 1인 견적에는 누계 제한을 붙이지 않는다" do
    rules = ContractDecision::RuleSet.current
    q = ContractDecision::QuotationRequirement::Result.new(
      requirement: "SINGLE_ALLOWED", label: "1인 견적", legal_basis: [], conditions: [], notes: [], rule_id: "D30-1-1"
    )
    assert_nil L.call(rules: rules, agency_scope: "LOCAL_GOVERNMENT", contract_type: "goods", price: 10_000_000,
                      quotation: q, local_level: "SIGUNGU", prior_count: 9, prior_amount: 900_000_000)
  end

  # ── 기관 단위 구분 ───────────────────────────────────────────────
  test "NORMAL: 기관 단위(본청·소속·하부·의회사무기구) 구분과 공사·물품·용역 합산을 안내한다" do
    notes = limit(call(estimated_price: 10_000_000))[:notes].join("\n")
    assert_includes notes, "본청·소속 행정기관·하부 행정기관·의회사무기구별로 따로"
    assert_includes notes, "공사·물품·용역은 합쳐서"
  end

  # ── 교육행정기관: 교육부 장관이 정함 — 지방자치단체 한도를 대입하지 않는다 ──
  %w[EDUCATION_OFFICE PUBLIC_SCHOOL].each do |scope|
    test "EXCEPTION: #{scope} — 교육부·관할 교육청 기준 미확인, 지자체 한도로 판정하지 않는다" do
      r = call(agency_scope: scope, estimated_price: 10_000_000, local_level: "SIGUNGU", prior_count: 9, prior_amount: 290_000_000)
      assert_equal "DELEGATED_TO_EDUCATION", limit(r)[:status]
      assert_empty limit(r)[:exceeded]
      assert_nil limit(r)[:level]
      assert_includes limit(r)[:headline], "미확인"
      assert_equal L::PENDING_LABEL, r.quotation.label
      assert_equal "SINGLE_ALLOWED", r.quotation.requirement
    end
  end

  # ── 일부만 입력 ─────────────────────────────────────────────────
  test "EDGE: 건수만 넣고 이미 넘으면 초과, 아직 안 넘으면 금액 확인 필요" do
    over = call(estimated_price: 10_000_000, local_level: "SIGUNGU", prior_count: 5)
    assert_equal "EXCEEDS_LIMIT", limit(over)[:status]
    partial = call(estimated_price: 10_000_000, local_level: "SIGUNGU", prior_count: 1)
    assert_equal "UNVERIFIED", limit(partial)[:status]
    assert_equal [ "PRIOR_AMOUNT" ], limit(partial)[:missing_inputs].map { |m| m[:factor] }
  end

  test "EDGE: 기관 구분 없이 누계만 넣으면 한도를 고르지 않는다" do
    r = call(estimated_price: 10_000_000, prior_count: 9, prior_amount: 0)
    assert_equal "UNVERIFIED", limit(r)[:status]
    assert_equal [ "LOCAL_LEVEL" ], limit(r)[:missing_inputs].map { |m| m[:factor] }
  end

  test "EXCEPTION: 음수·문자 누계는 «모름»으로 본다 — 0으로 바꾸지 않는다" do
    r = call(estimated_price: 10_000_000, local_level: "SIGUNGU", prior_count: "-1", prior_amount: "abc")
    assert_equal "UNVERIFIED", limit(r)[:status]
    assert_equal %w[PRIOR_COUNT PRIOR_AMOUNT], limit(r)[:missing_inputs].map { |m| m[:factor] }
  end

  # ── 원문에 없는 것: 추정가격 vs 계약금액, 시행 전 계약 ───────────────
  test "NORMAL: 원문이 정하지 않은 금액 기준·시행 전 계약 포함 여부는 단정하지 않고 표시한다" do
    notes = limit(call(estimated_price: 10_000_000))[:notes].join("\n")
    assert_includes notes, "추정가격으로 셀지 계약금액(부가가치세 포함)으로 셀지 예규에 적혀 있지 않습니다"
    assert_includes notes, "시행일(2026-11-06) 전에 맺은"
    assert_includes notes, "시행일 이후 최초 입찰공고 및 수의계약 안내 공고분부터 적용한다"
  end

  # ── 적용 범위: 금액기준 1인 견적(시행령 제30조제1항제2호)에만 ─────────
  test "NORMAL: 가목·나목(청년창업·사회적기업 등 5천만원 이하)에도 적용된다" do
    r = call(estimated_price: 40_000_000, counterparty_type: "YOUTH_STARTUP")
    assert_equal "SINGLE_ALLOWED", r.quotation.requirement
    assert_equal "UNVERIFIED", limit(r)[:status]
  end

  test "EDGE: 2인 이상 견적 판정·경쟁입찰·정보 부족에는 붙지 않는다" do
    assert_nil limit(call(estimated_price: 60_000_000, counterparty_type: "YOUTH_STARTUP"))
    assert_nil limit(call(estimated_price: 30_000_000))
    assert_nil limit(call(estimated_price: 300_000_000, contract_type: "construction_special"))
  end

  test "NORMAL: 입력 기록에 누계 입력값을 남긴다" do
    r = call(estimated_price: 10_000_000, local_level: "SIDO", prior_count: 2, prior_amount: 1_000)
    assert_equal "SIDO", r.input[:local_level]
    assert_equal 2, r.input[:prior_count]
  end

  # ── 규칙집 fail-closed ─────────────────────────────────────────
  {
    "한도 건수가 문자"            => ->(c) { c["levels"]["SIGUNGU"]["max_count"] = "5" },
    "한도 없음"                  => ->(c) { c["levels"] = {} },
    "건수 제외 기준 없음"          => ->(c) { c["counting"].delete("count_exempt_below") },
    "금액기준이 아닌 견적 예외에 적용" => ->(c) { c["applies_to_quotation_rules"] = [ "D30-1-1" ] },
    "교육 위임 기관 불명"          => ->(c) { c["education_delegation"]["agency_scope"] = [ "MARS" ] }
  }.each do |label, mutate|
    test "EXCEPTION: 규칙집 fail-closed — #{label}" do
      raw = ContractDecision::RuleSet.current.raw.deep_dup
      mutate.call(raw["single_quote_cumulative_limit"])
      assert_raises(ContractDecision::RuleSet::InvalidRuleError) { ContractDecision::RuleSet.new(raw).validate! }
    end
  end

  test "EXCEPTION: 규칙집 fail-closed — 근거 조항 위치 없음" do
    raw = ContractDecision::RuleSet.current.raw.deep_dup
    raw["single_quote_cumulative_limit"]["counting"].delete("source_locator")
    assert_raises(ContractDecision::RuleSet::MissingProvenanceError) { ContractDecision::RuleSet.new(raw).validate! }
  end
end
