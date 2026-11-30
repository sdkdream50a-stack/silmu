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
  OTHER_SEEDS = %w[db/seeds/topic_inspection.rb db/seeds/howto_steps.rb db/seeds/audit_cases.rb].freeze

  def read(path) = Rails.root.join(path).read

  def corrected_texts
    VIEWS.map { |p| read(p) } + [ read(SEED) ] + OTHER_SEEDS.map { |p| read(p) } +
      M::GUARDS.keys.map { |slug| JSON.generate(M.values(slug)) }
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

  test "지연이자: 검사 기한이 아니라 제67조 지급기한 초과로 생기고, 제68조 금고 연체이자율로 계산한다" do
    corrected_texts.each do |text|
      refute_match(/기준금리/, text)
      refute_match(/미검사 시 지급 기한에 지연이자/, text)
      refute_match(/14일 이내 미완료 시 지연이자/, text)
      refute_match(/지방재정법 시행령에서 정하는 이율/, text)
      refute_match(/5일 이내[^\n<]{0,20}\(시행령 제68조\)/, text) # 지급기한은 제67조
      refute_match(/국세기본법 시행규칙/, text)
      refute_match(/지연이자율 \(지방계약법 시행령 제66조\)/, text) # 제66조는 감독·검사 겸직
      refute_match(/14일 이내[^\n<]{0,30}미완료 시 지연이자 발생/, text)
      refute_match(/발주기관 귀책으로 지급이 지연된 것이므로 지연이자 발생/, text)
      refute_match(/14일 이내\*\*에 기성대가/, text)
      refute_match(/납품일로부터 14일 이내 검사/, text)
      refute_match(/특례 종료 \(2026\.6\.30 만료\)/, text)
    end
    reg = M.values("completion-payment-checklist")["regulation_content"]
    assert_includes reg, "#### 지연이자 (지방계약법 시행령 제68조)"
    assert_includes reg, "금고의 일반자금 대출 시 적용되는 연체이자율"
    insp = M.values("inspection")
    assert_includes insp["interpretation_content"], "검사 기한 초과 자체에 대한 이자 규정은 없습니다"
    assert_includes insp["qa_content"], "검사 완료일부터 5일 이내입니다(시행령 제67조제4항)"
    assert_includes insp["howto_steps"][5]["text"], "§67①"
    resources = read("app/views/guides/resources.html.erb")
    assert_includes resources, "대가 지급기한(시행령 제67조: 청구를 받은 날부터 5일, 공휴일·토요일 제외)까지 지급하지 못했을 때 생깁니다(시행령 제68조)"
    assert_includes resources, "지급기한 다음 날부터 지급하는 날까지의 일수 × 미지급금액 × 지정 금고의 일반자금 대출 시 적용되는 연체이자율"
    v = M.values("payment")
    assert_includes v["qa_content"], "금고의 일반자금 대출 시 적용되는 연체이자율"
    assert_includes v["qa_content"], "검사 기한(제64조, 14일)을 넘긴 것만으로 생기지는 않습니다"
    faq = v["faqs"].find { |f| f["question"].include?("이자") }
    assert_includes faq["answer"], "시행령 제68조"
    assert_includes faq["answer"], "연체이자율"
  end

  test "감사사례: 기준금리·÷365·검사 지연 일수 이자 계산을 쓰지 않고 제68조 계산식을 쓴다" do
    pay = M.values("audit_cases/payment-delay-no-interest")
    insp = M.values("audit_cases/inspection-delayed")
    seed = read("db/seeds/audit_cases.rb")
    [ *pay.values, *insp.values, seed ].each do |text|
      refute_match(%r{/ ?365}, text)
      refute_match(/연 3\.5%/, text)
      refute_match(/11일분 × 적용 이자율/, text)
      refute_match(/신고 후 9~10일 이내 검사/, text)
      refute_match(/5일\)을 12일 초과/, text)
    end
    assert_includes pay["lesson"], "금고의 일반자금 대출 시 적용되는 연체이자율(시행령 제68조)"
    assert_includes pay["detail"], "공휴일·토요일 제외"
    assert_includes pay["legal_basis"], "제68조(대가 지급 지연에 대한 이자)"
    assert_equal 4, JSON.parse(pay["checkpoints"]).size
    assert_includes insp["lesson"], "검사 지연 자체에 대한 이자 규정은 없지만"
    assert_includes insp["detail"], "검사 지연 일수가 아니라"
    escape = { "\\" => "\\\\", '"' => '\\"', "\n" => "\\n" }
    [ *pay.except("checkpoints").values, *insp.values ].each do |v| # 시드도 같은 정정본(시드 재실행 시 되돌아가지 않게)
      assert_includes seed, %("#{v.gsub(/[\\"\n]/) { |c| escape[c] }}")
    end
  end

  test "데이터 파일과 가드 필드가 일치한다" do
    M::GUARDS.each { |slug, g| assert_equal g.keys.sort, M.values(slug).keys.sort, slug }
  end

  test "운영값이 가드와 다르면 아무것도 쓰지 않고 실패한다" do
    setup_topics { |_slug, _f, v| v }
    other = Topic.find_by!(slug: "inspection")
    other.update_columns(qa_content: "다른 사람이 고친 값")
    payment = Topic.find_by!(slug: "payment")
    payment.update_columns(commentary: "옛값처럼 보이지만 가드와 다른 값")
    error = assert_raises(RuntimeError) { M.run!(dry_run: false) }
    assert_match "아무것도 쓰지 않음", error.message
    assert_equal "다른 사람이 고친 값", other.reload.qa_content
    assert_equal "옛값처럼 보이지만 가드와 다른 값", payment.reload.commentary
  end

  test "이미 정정본이면 변경 없이 통과한다(멱등)" do
    setup_topics { |_slug, _f, v| v }
    assert M.run!(dry_run: false).all? { |p| p[:changes].empty? }
  end

  test "운영 원본에 적용 → 재실행 무변경 → 되돌리기로 원본 복원" do
    olds = M.originals
    assert_equal M::GUARDS.transform_values { |g| g.keys.sort }, olds.transform_values { |f| f.keys.sort }
    M::GUARDS.each { |slug, g| g.each { |f, guard| assert_equal guard, M.fingerprint(olds[slug][f]), "#{slug}.#{f} 원본≠가드" } }
    setup_topics { |slug, f, _v| olds[slug][f] }

    assert_equal 16, M.run!(dry_run: true).sum { |p| p[:changes].size }
    assert_equal olds["payment"]["qa_content"], Topic.find_by!(slug: "payment").qa_content # dry-run 무변경
    M.run!(dry_run: false)
    M::GUARDS.each { |slug, g| g.each_key { |f| assert_equal M.canonical(M.values(slug)[f]), M.canonical(M.find_record(slug)[f]) } }
    assert M.run!(dry_run: false).all? { |p| p[:changes].empty? }

    M.rollback!(dry_run: false)
    M::GUARDS.each { |slug, g| g.each_key { |f| assert_equal M.canonical(olds[slug][f]), M.canonical(M.find_record(slug)[f]) } }
  end

  test "되돌리기는 정정 뒤 다른 사람이 고친 필드가 있으면 아무것도 쓰지 않는다" do
    setup_topics { |_slug, _f, v| v }
    Topic.find_by!(slug: "inspection").update_columns(practical_tips: "후속 수정")
    assert_raises(RuntimeError) { M.rollback!(dry_run: false) }
    assert_equal M.values("payment")["qa_content"], Topic.find_by!(slug: "payment").qa_content
  end

  private

  def setup_topics
    M::GUARDS.each_key do |key|
      record =
        if key.start_with?(M::AUDIT_CASE_PREFIX)
          AuditCase.find_or_initialize_by(slug: key.delete_prefix(M::AUDIT_CASE_PREFIX)).tap { |a| a.title ||= key }
        else
          Topic.find_or_initialize_by(slug: key).tap { |t| t.name ||= key }
        end
      M.values(key).each { |field, v| record[field] = yield(key, field, v) }
      record.save!(validate: false)
    end
  end
end
