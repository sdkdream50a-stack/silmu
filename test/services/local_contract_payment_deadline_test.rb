require "test_helper"

LOCAL_CONTRACT_PAYMENT_DEADLINE_LIBRARY_ONLY = true unless defined?(LOCAL_CONTRACT_PAYMENT_DEADLINE_LIBRARY_ONLY)
load Rails.root.join("db/content_migrations/20261130090000_local_contract_payment_deadline.rb").to_s

# 2026-11-30 지방계약 검사·대가 지급 기한 정정 — 원문 대조 결과 회귀 테스트
#   시행령 제64조①(14일, 고시 시 7일) · 제67조①(청구일부터 5일, 고시 시 3일, 공휴일·토요일 제외)
#   고시 제2025-47호: 제64조①·제67조① 특례 2025.12.31.까지
#   고시 제2025-72호: 제26조②·제37조①·제51조①1·2·⑤만 2026.6.30.까지 (검사·지급 없음)
class LocalContractPaymentDeadlineTest < ActiveSupport::TestCase
  M = LocalContractPaymentDeadline20261130
  VIEWS = %w[
    app/views/guides/resources.html.erb
    app/views/topics/flowcharts/_payment.html.erb
    app/views/topics/flowcharts/_inspection.html.erb
    app/views/topics/flowcharts/_completion_payment_checklist.html.erb
  ].freeze
  SEED = "db/seeds/topic_payment.rb".freeze

  def read(path) = Rails.root.join(path).read

  def corrected_texts
    VIEWS.map { |p| read(p) } + [ read(SEED), JSON.generate(M.values("payment")) ]
  end

  test "검사·지급 단축 특례를 2026.6.30. 종료나 제2025-72호로 안내하지 않는다" do
    corrected_texts.each do |text|
      refute_match(/(3일|7일)\s*단축\s*특례는\s*2026/, text)
      refute_match(/한시적\s*7일/, text)
      refute_match(/(검사|대금지급|지급)\s*기한?[^\n"]{0,30}6\.30\s*이전\s*공고분은\s*특례\s*유지/, text)
      refute_match(/한시적 특례\(2026\.6\.30 종료\)/, text)
      refute_match(/공고분은 공고일 기준으로 특례가 유지/, text) # 고시 부칙에 경과규정 없음
    end
  end

  test "검사와 지급 기간을 더한 19일을 안내하지 않는다" do
    corrected_texts.each { |text| refute_match(/19\s*일/, text) }
  end

  test "원칙 기한·기산일·특례 종료일과 원문 링크가 남아 있다" do
    payment = read("app/views/topics/flowcharts/_payment.html.erb")
    assert_includes payment, "청구를 받은 날부터 원칙적으로 <strong>5일 이내</strong>(공휴일·토요일 제외)"
    assert_includes payment, "2025.12.31. 종료"
    assert_includes payment, "admRulSeq=2100000260934"
    assert_includes payment, "admRulSeq=2100000270254"
    assert_includes payment, "lsJoLnkSeq=1033468637"

    inspection = read("app/views/topics/flowcharts/_inspection.html.erb")
    assert_includes inspection, "통지받은 날부터 원칙적으로 <strong>14일 이내</strong>"
    assert_includes inspection, "2025.12.31. 종료"

    resources = read("app/views/guides/resources.html.erb")
    notice = resources.lines.find { |l| l.include?("2026년 지방계약 한시적 특례 종료 안내") }
    assert_includes notice, "검사 7일·지급 3일 단축 특례는 2025.12.31.(고시 제2025-47호)에 끝났고"
    assert_includes notice, "공휴일·토요일 제외"
    assert_includes notice, "2026.6.30. 종료" # 보증금·수의계약 특례는 그대로
    assert_includes notice, "admRulSeq=2100000260934"
  end

  test "운영 정정본: 지방자치단체 14일 지급 오류가 없고 5일·제67조가 있다" do
    v = M.values("payment")
    refute_match(/지방자치단체: 검사 완료일로부터 <strong>14일/, v["commentary"])
    assert_includes v["commentary"], "시행령 제67조제1항"
    assert_includes v["qa_content"], "공휴일·토요일 제외"
    assert_includes v["qa_content"], "2025년 12월 31일"
    assert_includes v["faqs"].first["answer"], "원칙적으로 5일 이내"
  end

  test "데이터 파일과 가드 필드가 일치한다" do
    M::GUARDS.each { |slug, g| assert_equal g.keys.sort, M.values(slug).keys.sort, slug }
  end

  test "운영값이 가드와 다르면 아무것도 쓰지 않고 실패한다" do
    topic = setup_payment { |_f, _v| "다른 사람이 고친 값" }
    error = assert_raises(RuntimeError) { M.run!(dry_run: false) }
    assert_match "아무것도 쓰지 않음", error.message
    assert_equal "다른 사람이 고친 값", topic.reload.qa_content
  end

  test "이미 정정본이면 변경 없이 통과한다(멱등)" do
    setup_payment { |_f, v| v }
    assert M.run!(dry_run: false).all? { |p| p[:changes].empty? }
  end

  private

  def setup_payment
    topic = Topic.find_or_initialize_by(slug: "payment")
    topic.name ||= "payment"
    M.values("payment").each { |field, v| topic[field] = yield(field, v) }
    topic.save!(validate: false)
    topic
  end
end
