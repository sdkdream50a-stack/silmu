# 공개 콘텐츠 법령 정정 — 지방계약 검사·대가 지급 기한·지연이자
#   (topics/payment · topics/inspection · topics/completion-payment-checklist)
#
# 무엇을 고치나 (기준일 2026-11-30, 국가법령정보센터 원문 대조)
#   · "이행완료 통보부터 최대 19일" (qa_content Q1 · faqs 1번) 삭제
#     → 검사 14일(이행 완료 통지일부터)과 지급 5일(청구를 받은 날부터, 공휴일·토요일 제외)은
#       기산일이 달라 따로 센다고 안내
#   · 실무자 해설의 "지방자치단체: 검사 완료일로부터 14일 이내" 오류(국가기관 5일과 대비한 문장) 삭제
#     → 검사 14일(제64조①)·지급 5일(제67조①)로 교체
#   · 3일·7일 단축은 행안부 고시가 기간을 정한 때만 적용, 제2025-47호의 검사·지급 특례는
#     2025.12.31. 종료, 제2025-72호(2026.1.1.~6.30.)에는 제64조·제67조가 없음을 명시
#   · 지연이자(qa_content Q4 · faqs 4번): "지방재정법 시행령 이율"·"÷365" 삭제 → 제68조 계산식
#     (지급기한 다음 날~지급일 일수 × 미지급금액 × 지정 금고 일반자금 대출 연체이자율),
#     발생 조건은 검사 기한(제64조)이 아니라 대가 지급기한(제67조) 초과
#   · topics/inspection (qa_content·interpretation_content·faqs·howto_steps·practical_tips):
#     "14일 내 검사 안 하면 지연이자" → 검사 기한은 제64조, 지연이자는 제67조 지급기한 초과(제68조)
#     기성대가 "14일 이내 지급" → 5일(제67조④), 검사 기산일 "납품일·§63" → 통지받은 날·§64①
#   · topics/completion-payment-checklist regulation_content:
#     "지연이자율(시행령 제66조) 국세기본법 시행규칙 이자율 연 8.5%" → 제68조 금고 연체이자율,
#     검사 연장 단서 "계약서에서 정한 기간" → 행안부장관이 정하는 경우 7일 범위(제64조①)
#   · 감사사례 audit_cases/payment-delay-no-interest (issue·detail·lesson·checkpoints·legal_basis):
#     "한국은행 기준금리 + 2%p"·"÷365"·"약 9만원(×연 3.5%/365)"·"5일을 12일 초과"(공휴일 무시) → 제68조 계산식, 지급기한은 공휴일·토요일 제외
#   · 감사사례 audit_cases/inspection-delayed (detail·lesson):
#     "11일분(검사 지연 일수) × 이자율" → 지급기한 다음 날부터 지급일까지(제68조),
#     "검사 후 5일 → 신고 후 9~10일 안에 검사" 역산 → 기산일이 다름(제64조① 통지 / 제67조① 청구)
#
# 근거
#   지방계약법 시행령 제64조·제67조·제68조 [대통령령 제36853호, 2026.11.24. 시행]
#   행정안전부고시 제2025-47호 제2조(제64조①·제67조① 포함, 2025.12.31.까지)
#   행정안전부고시 제2025-72호 제2조(제26조②·제37조①·제51조①1·2·⑤만, 2026.6.30.까지)
#
# 안전장치 — 20261124090000_mas_settlement_official_corrections.rb 와 같다.
#   · 필드마다 2026-11-30 운영값 SHA256 앞 16자리 가드(운영 읽기로 산출). 다르면 아무것도 쓰지 않고 실패.
#   · 이미 새 값이면 건너뜀(멱등). DRY_RUN=1 이면 출력만.
#   · 되돌리기: rollback! (정정본 그대로인 필드만 원본 복원, DRY_RUN 지원)
require "digest"

module LocalContractPaymentDeadline20261130
  DATA_DIR = Rails.root.join("db/content_migrations/data/20261130_local_contract_payment_deadline")

  GUARDS = {
    "payment" => {
      "commentary" => "29a960ade7f6e1e6",
      "faqs" => "6537853bb3253e7f",
      "qa_content" => "d93a55b761b14a44"
    },
    "inspection" => {
      "faqs" => "bf858f0553f8600d",
      "howto_steps" => "3c2f29540bece44e",
      "interpretation_content" => "f01cc10d91cac498",
      "practical_tips" => "999da5a066f3f445",
      "qa_content" => "f95d17ba2b205219"
    },
    "completion-payment-checklist" => {
      "regulation_content" => "73818bf89239ca56"
    },
    "audit_cases/payment-delay-no-interest" => {
      "checkpoints" => "2245bb6c37cd6b4a",
      "detail" => "e5e6bbdcf12cfdd7",
      "issue" => "bf79dbfbc9c9bb13",
      "legal_basis" => "f4faea640dc8a704",
      "lesson" => "588311a44b2b9f23"
    },
    "audit_cases/inspection-delayed" => {
      "detail" => "87c39c2938f8435a",
      "lesson" => "c0b6a5067682a489"
    }
  }.freeze

  AUDIT_CASE_PREFIX = "audit_cases/".freeze

  module_function

  # 키가 "audit_cases/<slug>" 면 감사사례, 아니면 토픽. (Topic#audit_cases 연관과 무관 — 컬럼을 직접 쓴다)
  def find_record(key)
    if key.start_with?(AUDIT_CASE_PREFIX)
      AuditCase.find_by!(slug: key.delete_prefix(AUDIT_CASE_PREFIX))
    else
      Topic.find_by!(slug: key)
    end
  end

  def read_field(record, field) = record.read_attribute(field)

  def values(slug)
    Dir[DATA_DIR.join(slug, "*")].sort.to_h do |path|
      field = File.basename(path).sub(/\.(md|json)\z/, "")
      raw = File.read(path, encoding: "UTF-8")
      [ field, path.end_with?(".json") ? JSON.parse(raw) : raw ]
    end
  end

  def canonical(value)
    return value.to_s unless value.is_a?(Array) || value.is_a?(Hash)

    JSON.generate(value.is_a?(Array) ? value.map { |h| h.is_a?(Hash) ? h.sort.to_h : h } : value.sort.to_h)
  end

  def fingerprint(value)
    Digest::SHA256.hexdigest(canonical(value))[0, 16]
  end

  def plan
    mismatches = []
    plans = GUARDS.map do |slug, guards|
      record = find_record(slug)
      new_values = values(slug)
      raise "#{slug}: 데이터 파일과 가드 필드가 다름" unless new_values.keys.sort == guards.keys.sort

      changes = {}
      guards.each do |field, guard|
        current = read_field(record, field)
        next if canonical(current) == canonical(new_values[field])

        if fingerprint(current) == guard
          changes[field] = new_values[field]
        else
          mismatches << "#{slug}.#{field} (운영값 #{fingerprint(current)} ≠ 기대 #{guard})"
        end
      end
      { record: record, label: slug, changes: changes }
    end
    [ plans, mismatches ]
  end

  def run!(dry_run: ENV["DRY_RUN"].present?)
    plans, mismatches = plan
    if mismatches.any?
      raise "운영값이 검증 시점과 달라 중단 — 아무것도 쓰지 않음: #{mismatches.join(', ')}"
    end

    plans.each do |p|
      puts "[#{dry_run ? 'dry-run' : 'apply'}] #{p[:label]}: #{p[:changes].keys.join(', ').presence || '변경 없음(이미 반영)'}"
    end
    return plans if dry_run

    Topic.transaction do
      plans.each { |p| p[:record].update!(p[:changes]) if p[:changes].any? }
    end
    plans
  end

  # 되돌리기 — 정정본 그대로인 필드만 2026-11-30 운영 원본(_rollback/originals.json)으로 복원.
  #   그 사이 다른 사람이 고친 필드가 있으면 아무것도 쓰지 않고 실패한다.
  def originals
    JSON.parse(File.read(DATA_DIR.join("_rollback/originals.json"), encoding: "UTF-8"))
  end

  def rollback!(dry_run: ENV["DRY_RUN"].present?)
    olds = originals
    mismatches = []
    plans = GUARDS.map do |slug, guards|
      record = find_record(slug)
      changes = {}
      guards.each_key do |field|
        current = canonical(read_field(record, field))
        next if current == canonical(olds.dig(slug, field))

        if current == canonical(values(slug)[field])
          changes[field] = olds.dig(slug, field)
        else
          mismatches << "#{slug}.#{field}"
        end
      end
      { record: record, label: slug, changes: changes }
    end
    raise "정정 뒤 다른 변경이 있어 되돌리기 중단 — 아무것도 쓰지 않음: #{mismatches.join(', ')}" if mismatches.any?

    plans.each { |p| puts "[#{dry_run ? 'dry-run' : 'rollback'}] #{p[:label]}: #{p[:changes].keys.join(', ').presence || '이미 원본'}" }
    return plans if dry_run

    Topic.transaction { plans.each { |p| p[:record].update!(p[:changes]) if p[:changes].any? } }
    plans
  end
end

LocalContractPaymentDeadline20261130.run! unless defined?(LOCAL_CONTRACT_PAYMENT_DEADLINE_LIBRARY_ONLY)
