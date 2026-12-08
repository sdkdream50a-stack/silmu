# frozen_string_literal: true

# 2026-12-08 private-contract-limit-guide 재검증 — 「지방자치단체 입찰 및 계약 집행기준」(행정안전부 예규 제395호,
# 2026. 11. 6. 시행) 제5장 제3절 2. 다. «1인 견적서 제출 가능 수의계약의 체결제한»을 본문에 반영한 뒤 검증일을 기록한다.
# (db/seeds/guides.rb · db/content_migrations/20261208090000_private_contract_single_quote_cumulative_limit.rb)
# 파일 이름 순서상 2026-09-28 검증 seed 뒤에 실행되어 그 값을 덮어쓴다. verification_source ≤200, verification_method ≤32.

slug = "private-contract-limit-guide"
source = "법제처 — 지방계약법 시행령 §25①5호·§30①2호(시행 2026.11.24.), 집행기준 예규 제395호(시행 2026.11.6.) 제5장 제3절 2. 가·다(1인 견적 동일업체 연 5회·2억/7회·3억, 교육청은 교육부 기준)·부칙 적용례"
method = "law.go.kr 1:1 대조 (운영 정본 확인)"
abort "❌ source 200자 초과: #{source.length}" if source.length > 200
abort "❌ method 32자 초과: #{method.length}" if method.length > 32

g = Guide.find_by(slug: slug)
if g
  g.update_columns(verification_source: source, verification_method: method, last_verified_at: Date.new(2026, 12, 8))
  puts "✅ E-E-A-T 검증 슬롯 채움 1/1건 (2026-12-08 — #{slug})"
else
  puts "⚠️  미발견 slug: #{slug}"
end
