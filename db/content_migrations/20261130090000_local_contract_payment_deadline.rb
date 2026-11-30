# 공개 콘텐츠 법령 정정 — 지방계약 검사·대가 지급 기한 (topics/payment)
#
# 무엇을 고치나 (기준일 2026-11-30, 국가법령정보센터 원문 대조)
#   · "이행완료 통보부터 최대 19일" (qa_content Q1 · faqs 1번) 삭제
#     → 검사 14일(이행 완료 통지일부터)과 지급 5일(청구를 받은 날부터, 공휴일·토요일 제외)은
#       기산일이 달라 따로 센다고 안내
#   · 실무자 해설의 "지방자치단체: 검사 완료일로부터 14일 이내" 오류(국가기관 5일과 대비한 문장) 삭제
#     → 검사 14일(제64조①)·지급 5일(제67조①)로 교체
#   · 3일·7일 단축은 행안부 고시가 기간을 정한 때만 적용, 제2025-47호의 검사·지급 특례는
#     2025.12.31. 종료, 제2025-72호(2026.1.1.~6.30.)에는 제64조·제67조가 없음을 명시
#
# 근거
#   지방계약법 시행령 제64조·제67조·제68조 [대통령령 제36853호, 2026.11.24. 시행]
#   행정안전부고시 제2025-47호 제2조(제64조①·제67조① 포함, 2025.12.31.까지)
#   행정안전부고시 제2025-72호 제2조(제26조②·제37조①·제51조①1·2·⑤만, 2026.6.30.까지)
#
# 안전장치 — 20261124090000_mas_settlement_official_corrections.rb 와 같다.
#   · 필드마다 2026-11-30 운영값 SHA256 앞 16자리 가드. 다르면 아무것도 쓰지 않고 실패.
#   · 이미 새 값이면 건너뜀(멱등). DRY_RUN=1 이면 출력만.
require "digest"

module LocalContractPaymentDeadline20261130
  DATA_DIR = Rails.root.join("db/content_migrations/data/20261130_local_contract_payment_deadline")

  GUARDS = {
    "payment" => {
      "commentary" => "29a960ade7f6e1e6",
      "faqs" => "6537853bb3253e7f",
      "qa_content" => "d93a55b761b14a44"
    }
  }.freeze

  module_function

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
      record = Topic.find_by!(slug: slug)
      new_values = values(slug)
      raise "#{slug}: 데이터 파일과 가드 필드가 다름" unless new_values.keys.sort == guards.keys.sort

      changes = {}
      guards.each do |field, guard|
        current = record.public_send(field)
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
end

LocalContractPaymentDeadline20261130.run! unless defined?(LOCAL_CONTRACT_PAYMENT_DEADLINE_LIBRARY_ONLY)
