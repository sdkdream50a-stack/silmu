# frozen_string_literal: true

require "test_helper"

# 2026-12-08 1인 견적 수의계약 체결제한(행정안전부 예규 제395호, 2026. 11. 6. 시행) 반영과
# 수의계약 사유서 토픽의 사유·금액 원문 대조 정정 회귀. 원문 조항은 마이그레이션 머리말 참조.
class PrivateContractSingleQuoteCumulativeLimitContentTest < ActiveSupport::TestCase
  MIGRATION = Rails.root.join("db/content_migrations/20261208090000_private_contract_single_quote_cumulative_limit.rb")
  PREV_SRC = Rails.root.join("db/content_migrations/20260928230000_nontool_legal_content_fixes.rb").read
  # 2026-09-28 정정 결과 = 이번 정정 직전의 운영 값
  GUIDE_0928 = eval(PREV_SRC[/^guide_new = (\{.*?\n\})\n/m, 1]).freeze # rubocop:disable Security/Eval
  EDITS = eval(MIGRATION.read[/^county = .*?^\]\n/m]).freeze # rubocop:disable Security/Eval
  SOURCE_0928 = Rails.root.join("db/seeds/zz_guide_verification_2026_09_28_private_contract_limit.rb").read[/^source = "(.*)"$/, 1]

  # 운영 토픽(2026-12-08 화면)과 같은 모양의 옛 본문. regulation·qa·tips 는 저장소 seed 가 없다.
  REGULATION_OLD = <<~MD
    ## 행정안전부 예규 (지방자치단체 입찰 및 계약집행기준)

    ### 제2장 수의계약 — 사유서 작성 기준

    「지방자치단체를 당사자로 하는 계약에 관한 법률 시행령」 제25조 및 예규 제2장은 수의계약 체결 요건과 사유서 작성 기준을 구체적으로 규정한다.

    **수의계약 허용 사유 (시행령 제25조)**

    ① **소액 수의계약**: 추정 가격이 2천만 원 미만(공사는 3천만 원 미만)인 경우
    ② **천재지변 및 긴급 대응**: 재해 복구, 긴급 방역 등 경쟁 입찰에 부칠 여유가 없는 경우
    ③ **특정 기술·특허**: 특허권·실용신안권 등으로 경쟁이 불가한 경우
    ④ **재공고 입찰 유찰**: 2회 이상 유찰된 경우 최초 예정 가격의 89.745% 이상으로 수의계약
    ⑤ **국가안보**: 계약 내용의 기밀 유지가 필요한 경우
    ⑥ **전문업체 부재**: 해당 지역에 경쟁 참여 가능 업체가 1개사뿐인 경우

    **소액 수의계약 절차**

    - 2인 이상으로부터 견적서 징구 (추정가격 2천만원 초과인 경우, 청년창업·여성·장애인·사회적기업 등은 5천만원 초과 — 시행령 제30조 제1항)
    - 최저가 견적업체를 원칙으로 선정 (정당한 이유 없이 고가 업체 선정 금지)
    - 견적 비교표를 사유서에 첨부
  MD
  QA_OLD = <<~MD
    **Q1. 수의계약을 할 수 있는 금액 기준이 있나요?**
    **A**: 국가계약법 기준으로 추정가격 2천만원 이하 물품·용역, 5천만원 이하 공사는 수의계약이 가능합니다. 지방계약법은 기준이 다를 수 있으므로 해당 기관 규정을 확인해야 합니다.

    **Q3. 유찰 후 수의계약을 할 때 조건을 바꿀 수 있나요?**
    **A**: 2회 이상 유찰 후 수의계약 시에는 최초 입찰 조건과 동일한 조건으로 계약을 체결해야 합니다.
  MD
  TIPS_OLD = <<~MD
    ### ⚠️ 주요 수의계약 허용 사유

    **금액 기준**:
    - 추정가격 **2천만원 이하** 물품·용역
    - 추정가격 **5천만원 이하** 공사

    **특수 사유**:
    - 특허품, 실용신안품 또는 독점 공급 물품
    - 군사 기밀 또는 국가 안보 관련 사업
    - 재입찰 2회 유찰 후 (동일 조건)

    ### ⚠️ 주의사항
    - 수의계약도 2인 이상 견적 징수 원칙 (소액 제외)
  MD
  RULE_OLD = <<~MD
    ## 입찰 및 계약집행기준 (예규 제332호)

    ### 수의계약 사유서 필수 기재 항목

    #### 2. 법령 근거 (필수)
    - 지방계약법 제9조 제1항 단서
    - 지방계약법 시행령 제25조 제1항 제○호
    - 입찰 및 계약집행기준 제○조
  MD
  HOWTO_OLD = [
    { "name" => "4단계 — 분할계약 검토", "text" => "동일 사업 목적·시기의 다른 계약과 분할 우려 여부 자체 점검. 분할 의심 시 통합계약 또는 경쟁입찰 전환.", "url" => "/topics/split-contract" },
    { "name" => "5단계 — 사유서 결재", "text" => "계약담당관 → 부서장 → 회계과 → 행정실장(또는 총무국장) → 결재권자.", "url" => nil }
  ].freeze
  FAQS_OLD = [
    { "question" => "유찰 후 수의계약을 할 때 사유서에 무엇을 적나요?",
      "answer" => "1·2차 입찰 공고일·공고번호, 각 입찰의 응찰 현황과 유찰 사유, 수의계약 예정금액이 최초 예정가격의 89.745% 이상임을 명시하고, 상대자 선정 방법을 기재해야 합니다. 단순히 '2회 유찰'만 적으면 부족하며, 최초 입찰과 동일한 조건으로 체결해야 합니다." },
    { "question" => "특허품이라고 하면 무조건 수의계약이 가능한가요?", "answer" => "아닙니다." }
  ].freeze

  FLAT = lambda do |v|
    case v
    when String then v
    when Array then v.map { |x| FLAT.call(x) }.join("\n")
    when Hash then v.values.map { |x| FLAT.call(x) }.join("\n")
    else ""
    end
  end

  # 값 안에서 new → old 를 되돌린다(롤백 절차와 같다). 각 new 는 정확히 1회 있어야 한다.
  def reverse_edits(value, klass, slug, field)
    EDITS.select { |k, s, f, _, _| k == klass && s == slug && f == field }.reverse_each do |_, _, _, old, new|
      json = value.to_json
      assert_equal 1, FLAT.call(value).scan(new).size, "seed 에 new 가 1회가 아님: #{klass}/#{slug}/#{field}: #{new[0, 30]}"
      value = JSON.parse(json.sub(new.to_json[1..-2]) { old.to_json[1..-2] })
    end
    value
  end

  setup do
    capture_io { load Rails.root.join("db/seeds/guides.rb") }
    @seed = %w[private-contract-limit-guide single-quote-guide].index_with do |slug|
      Guide.find_by!(slug: slug).attributes.slice("summary", "description", "sections")
    end

    limit = Guide.find_by!(slug: "private-contract-limit-guide")
    limit.update_columns(GUIDE_0928.slice("summary", "description", "sections").merge(
      "view_count" => 444, "last_verified_at" => Time.zone.local(2026, 9, 28),
      "verification_source" => SOURCE_0928, "verification_method" => "law.go.kr 1:1 대조 (운영 정본 확인)"
    ))
    single = Guide.find_by!(slug: "single-quote-guide")
    single.update_columns("sections" => reverse_edits(single.sections, Guide, "single-quote-guide", "sections"))

    Topic.new(slug: "private-contract-justification", name: "수의계약 사유서 작성법", view_count: 777,
              regulation_content: REGULATION_OLD, qa_content: QA_OLD, practical_tips: TIPS_OLD,
              rule_content: RULE_OLD, howto_steps: HOWTO_OLD, faqs: FAQS_OLD).save!(validate: false)
  end

  def migrate(env = {})
    env.each { |k, v| ENV[k] = v }
    capture_io { load MIGRATION }.first
  ensure
    env.each_key { |k| ENV.delete(k) }
  end

  def topic = Topic.find_by!(slug: "private-contract-justification")
  def guide(slug) = Guide.find_by!(slug: slug)

  test "DRY_RUN 은 바꿀 필드만 보여 주고 아무것도 쓰지 않는다" do
    out = migrate("DRY_RUN" => "1")
    assert_includes out, "DRY_RUN changes=12"
    assert_includes topic.regulation_content, "89.745% 이상으로 수의계약"
    assert_equal GUIDE_0928["summary"], guide("private-contract-limit-guide").summary
    assert_includes FLAT.call(guide("single-quote-guide").sections), "제2장(소액 수의계약)"
  end

  test "적용하면 원문과 어긋난 문구가 사라지고 재실행은 0건이다" do
    assert_includes migrate, "changes=12"

    reg = topic.regulation_content
    [ "89.745", "국가안보", "1개사뿐", "제2장 수의계약", "예규 제2장", "3천만 원 미만" ].each { |s| assert_not_includes reg, s }
    [ "예규 제395호", "시행령 제26조제1항", "제25조제1항제8호아목", "제25조제1항제4호아목", "교육부 장관",
      "본청·소속 행정기관·하부 행정기관·의회사무기구별", "시·군·구(세종·제주 포함) 5회 이하·2억원 이하" ].each { |s| assert_includes reg, s }
    assert_includes reg, "- 견적 비교표를 사유서에 첨부\n- 1인 견적 수의계약"
    assert_includes reg, "② **천재지변 및 긴급 대응**", "건드리지 않는 사유가 바뀌었다"

    assert_not_includes topic.qa_content, "국가계약법 기준"
    assert_includes topic.qa_content, "시행령 제30조제1항제2호"
    assert_includes topic.qa_content, "**Q3.", "다른 문답이 사라졌다"
    assert_not_includes topic.qa_content, "최초 입찰 조건과 동일한 조건으로"
    assert_includes topic.qa_content, "보증금과 기한을 제외하고는"

    tips = topic.practical_tips
    [ "**5천만원 이하** 공사", "군사 기밀" ].each { |s| assert_not_includes tips, s }
    assert_includes tips, "전문공사 **2억원 이하**"
    assert_includes tips, "누계 **횟수·금액 제한**"

    assert_not_includes FLAT.call(topic.faqs), "89.745"
    assert_includes FLAT.call(topic.faqs), "시행령 제26조제1항"
    assert_equal 2, topic.faqs.size

    assert_includes topic.howto_steps.first["text"], "같은 기관 단위 누계 횟수·금액도 확인"
    assert_equal HOWTO_OLD.last, topic.howto_steps.last

    [ "제332호", "제○조" ].each { |s| assert_not_includes topic.rule_content, s }
    assert_includes topic.rule_content, "제○장 제○절"
    assert_equal 777, topic.view_count

    g = guide("private-contract-limit-guide")
    text = [ g.summary, g.description, FLAT.call(g.sections) ].join("\n")
    [ "누계 금액 한도가 없습니다", "누계 한도가 없", "[참고 · 시행 전]", "예규 제372호", "훈령 개정 확인 전" ].each { |s| assert_not_includes text, s }
    [ "예규 제395호", "7회 이하·3억원 이하", "추정가격 500만원 미만인 계약은 제한건수에는 넣지 않되 제한금액에는",
      "추정가격 200만원 미만인 공사 계약", "시행규칙」 제33조", "계약심의위원회", "교육부 장관이 정하여 관리",
      "최초 입찰공고 및 수의계약 안내 공고분부터", "명시되어 있지 않으므로" ].each { |s| assert_includes text, s }
    assert_equal Date.new(2026, 12, 8), g.last_verified_at.to_date
    assert_operator g.verification_source.length, :<=, 200
    assert_equal 444, g.view_count

    sq = FLAT.call(guide("single-quote-guide").sections)
    assert_not_includes sq, "제2장(소액 수의계약)"
    assert_includes sq, "5회 이하·2억원 이하"
    assert_includes sq, "교육청·공립학교는 교육부 기준"

    assert_includes migrate, "changes=0"
  end

  test "지문이 하나라도 어긋나면 전체를 되돌리고 아무것도 쓰지 않는다" do
    Topic.where(slug: "private-contract-justification").update_all(regulation_content: REGULATION_OLD.sub("⑤ **국가안보**", "⑤ **국가 안보**"))
    assert_raises(RuntimeError) { migrate }
    assert_includes topic.qa_content, "국가계약법 기준"
    assert_equal GUIDE_0928["sections"], guide("private-contract-limit-guide").sections
    assert_equal Date.new(2026, 9, 28), guide("private-contract-limit-guide").last_verified_at.to_date
  end

  test "seed 원본과 마이그레이션 결과가 같고, seed 를 되돌리면 2026-09-28 값이 된다" do
    migrate
    @seed.each do |slug, attrs|
      g = guide(slug)
      attrs.each { |field, v| assert_equal v, g.read_attribute(field), "#{slug}.#{field} 가 seed 와 다르다" }
    end

    seed_limit = @seed["private-contract-limit-guide"]
    %w[summary description sections].each do |field|
      assert_equal GUIDE_0928[field], reverse_edits(seed_limit[field], Guide, "private-contract-limit-guide", field),
                   "seed 를 되돌린 #{field} 가 2026-09-28 운영 값과 다르다 — edit 표와 seed 가 어긋남"
    end

    capture_io { load Rails.root.join("db/seeds/zz_guide_verification_2026_09_28_private_contract_limit.rb") }
    capture_io { load Rails.root.join("db/seeds/zz_guide_verification_2026_12_08_private_contract_limit.rb") }
    g = guide("private-contract-limit-guide")
    assert_equal Date.new(2026, 12, 8), g.last_verified_at.to_date
    assert_includes g.verification_source, "예규 제395호"

    topics_src = Rails.root.join("db/seeds/topics.rb").read
    howto_src = Rails.root.join("db/seeds/howto_steps.rb").read
    faqs_src = Rails.root.join("db/seeds/topic_faqs_backfill_2026_06_03_batch4.rb").read
    EDITS.select { |k, s, f, _, _| k == Topic && %w[rule_content howto_steps faqs].include?(f) }.each do |_, _, field, _, new|
      src = { "rule_content" => topics_src, "howto_steps" => howto_src, "faqs" => faqs_src }.fetch(field)
      assert_includes src, new, "seed 에 #{field} 정정이 없다"
    end
    assert_not_includes faqs_src, "89.745% 이상임을"
  end
end
