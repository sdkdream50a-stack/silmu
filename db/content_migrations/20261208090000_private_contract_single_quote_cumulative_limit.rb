# 수의계약 사유서·한도 안내 정정 — 1인 견적 수의계약 체결제한(예규 제395호) 반영과 사유 원문 대조 (2026-12-08)
#
# 원문(국가법령정보센터 1:1 대조, 2026-12-08):
#   「지방자치단체 입찰 및 계약 집행기준」 [시행 2026. 11. 6.] [행정안전부 예규 제395호, 2026. 11. 2., 일부개정]
#     제5장 제3절 2. 가. — 1인 견적 제출 가능 금액기준(추정가격 2천만원 이하, 여성·장애인·사회적기업 등 5천만원 이하)
#     제5장 제3절 2. 다. 1) — 시행령 제30조제1항제2호 수의계약을 지자체가 체결하면 동일 회계연도 내 동일 계약상대자와의
#                          계약 건수·금액 제한. 시행규칙 제33조 해당 및 추정가격 200만원 미만 공사 계약은 적용 제외.
#                          가) 제한건수 (시·군·구, 세종·제주) 5회 이하 / (시·도, 세종·제주 제외) 7회 이하
#                          나) 제한금액 (시·군·구, 세종·제주) 2억 이하 / (시·도, 세종·제주 제외) 3억 이하
#                       2) — 본청·소속 행정기관·하부 행정기관·의회사무기구별 구분, 계약분야(공사·물품·용역 등) 구분 없음,
#                          추정가격 500만원 미만 건은 제한건수 불산입·제한금액 산입 누계 관리
#                       3) — 예외는 법 제32조 계약심의위원회 심의 / 6) — 교육행정기관(교육청, 공립학교 등)은 교육부 장관이 정하여 관리
#     부칙 2. (일반적 적용례) — 시행일 이후 최초 입찰공고 및 수의계약 안내 공고분부터 적용
#     ※ 제한금액을 추정가격·계약금액 중 무엇으로 세는지, 시행 전 계약을 누계에 넣는지는 예규에 없다 → «기관 기준 확인»으로만 안내.
#   「지방자치단체를 당사자로 하는 계약에 관한 법률 시행령」 [시행 2026. 11. 24.] [대통령령 제36853호]
#     제25조제1항제5호 가목(건설공사 4억·전문공사 2억·그 밖의 공사 1억6천만원 이하)·나목(물품·용역 2천만원 이하)
#     제25조제1항제4호아목(생산자·소지자 1인) · 제8호아목(시험지·비밀문서 인쇄 등 비밀리에 할 필요)
#     제26조제1항(재공고입찰 불성립·낙찰자 없음 → 수의계약) · 제3항 본문(보증금·기한 외 최초 입찰 가격·조건 변경 불가)
#     제30조제1항제2호(1인 견적: 추정가격 2천만원 이하, 청년창업·여성·장애인기업·사회적기업 등 5천만원 이하)
#
# 고치는 것(운영 오류 → 원문):
#   Topic private-contract-justification
#     regulation_content: «예규 제2장 — 사유서 작성 기준»(예규에 없는 장) / 소액 «2천만 원 미만(공사 3천만 원 미만)» /
#       재공고 «최초 예정가격의 89.745% 이상»(근거 없음 — 89.745%는 2인 이상 견적 공사의 견적가격 하한) /
#       «국가안보»·«지역 업체 1개사뿐»(제8호아목·제4호아목 왜곡) → 원문, 1인 견적 누계 확인 1줄 추가
#     qa_content Q1: 국가계약법 기준·«5천만원 이하 공사» → 지방계약법 시행령 금액, 1인 견적과 체결제한
#     qa_content Q3: 유찰 수의계약 «동일한 조건» → 제26조제3항(보증금·기한 외 가격·조건 변경 불가)
#     practical_tips: «5천만원 이하 공사»·«군사 기밀» → 원문, 1인 견적 누계 확인 1줄 추가
#     faqs: 유찰 수의계약 «89.745% 이상» → 제26조제1항·제3항
#     howto_steps 4단계: 1인 견적 누계 확인 1문장 추가
#     rule_content: «입찰 및 계약집행기준 (예규 제332호)» 제목·«제○조»(예규는 장·절 체계) → 정정
#   Guide private-contract-limit-guide
#     «현행 법령에 연간 누계 한도 없음 / 행안부 발표는 시행 전 / 예규 제372호» → 예규 제395호 체결제한(2026. 11. 6. 시행)
#   Guide single-quote-guide
#     «특혜 의혹» 주의 → 체결제한 명시, 법령 표기 «제2장(소액 수의계약)» → «제5장 제3절 2.»
#
# 운영 적용(배포 후, 별도 승인 시에만):
#   bin/kamal app exec --reuse 'DRY_RUN=1 bin/rails runner "load Rails.root.join(%q{db/content_migrations/20261208090000_private_contract_single_quote_cumulative_limit.rb})"'
#   → 기대: DRY_RUN changes=12
#      (Topic regulation_content·qa_content·practical_tips·faqs·howto_steps·rule_content = 6
#       · Guide private-contract-limit-guide summary·description·sections = 3 + last_verified_at·verification_source = 2
#       · Guide single-quote-guide sections = 1)
#   bin/kamal app exec --reuse 'bin/rails silmu:content_migrate'   (적용 + 캐시 무효화) → 재실행 시 changes=0
#   확인: /topics/private-contract-justification · /guides/private-contract-limit-guide · /guides/single-quote-guide 에서
#         «89.745% 이상으로 수의계약»·«국가안보»·«연간 누계 한도가 없»·«[참고 · 시행 전]»·«예규 제372호» 가 사라지고 «예규 제395호» 가 보이는지.
#
# 동작: 필드별로 old 가 정확히 1회 있어야 바꾼다. 이미 new 이면 건너뛴다(삽입형은 new 가 old 를 품는다).
# 운영 본문 일부는 저장소 seed 가 없어(regulation_content·qa_content·practical_tips) 2026-12-08 운영 화면 문구에서 복원했다.
# 하나라도 어긋나면 전체 롤백하고 아무것도 쓰지 않는다 → DRY_RUN 에서 «fingerprint missing» 이 나오면 적용하지 말고 문구를 다시 대조한다.
# DRY_RUN=1 이면 바꿀 필드만 출력하고 쓰지 않는다. view_count 는 건드리지 않는다.
# 롤백: 같은 표의 new → old 역적용(검증 칸은 2026-09-28 값으로).

county = "시·군·구(세종·제주 포함) 5회 이하·2억원 이하, 시·도(세종·제주 제외) 7회 이하·3억원 이하"
exec_std = "「지방자치단체 입찰 및 계약 집행기준」"

edits = [
  # ── Topic 수의계약 사유서 작성법 · 법령 탭(regulation_content) ─────────────
  [ Topic, "private-contract-justification", "regulation_content",
    "제2장 수의계약 — 사유서 작성 기준",
    "제5장 수의계약 운영요령(예규 제395호, 2026. 11. 6. 시행) — 사유서 작성 시 확인할 기준" ],
  [ Topic, "private-contract-justification", "regulation_content",
    "「지방자치단체를 당사자로 하는 계약에 관한 법률 시행령」 제25조 및 예규 제2장은 수의계약 체결 요건과 사유서 작성 기준을 구체적으로 규정한다.",
    "「지방자치단체를 당사자로 하는 계약에 관한 법률 시행령」 제25조부터 제30조까지는 수의계약 사유와 견적 기준을, #{exec_std}(행정안전부 예규 제395호) 제5장은 수의계약 운영요령을 정한다. 아래 사유서 기재사항과 작성 원칙은 이 기준을 바탕으로 정리한 실무 안내이며 예규 원문이 아니다." ],
  [ Topic, "private-contract-justification", "regulation_content",
    "수의계약 허용 사유 (시행령 제25조)",
    "수의계약 허용 사유 (시행령 제25조·제26조)" ],
  [ Topic, "private-contract-justification", "regulation_content",
    "추정 가격이 2천만 원 미만(공사는 3천만 원 미만)인 경우",
    "시행령 제25조제1항제5호 — 추정가격 2천만원 이하 물품의 제조·구매 또는 용역, 건설공사(전문공사 제외) 4억원 이하·전문공사 2억원 이하·그 밖의 공사 1억6천만원 이하 등(청년창업기업·소기업·소상공인 등은 같은 호 다목~바목의 별도 한도)" ],
  [ Topic, "private-contract-justification", "regulation_content",
    "2회 이상 유찰된 경우 최초 예정 가격의 89.745% 이상으로 수의계약",
    "재공고입찰을 할 때 입찰이 성립하지 아니하거나 낙찰자가 없는 경우(시행령 제26조제1항). 보증금과 기한을 제외하고는 최초 입찰에 부칠 때에 정한 가격과 그 밖의 조건을 변경할 수 없다(같은 조 제3항 본문)" ],
  [ Topic, "private-contract-justification", "regulation_content",
    "**국가안보**: 계약 내용의 기밀 유지가 필요한 경우",
    "**비밀 유지 필요**: 시험지와 비밀문서의 인쇄 등 지방자치단체가 그 행위를 비밀리에 할 필요가 있는 경우(시행령 제25조제1항제8호아목)" ],
  [ Topic, "private-contract-justification", "regulation_content",
    "**전문업체 부재**: 해당 지역에 경쟁 참여 가능 업체가 1개사뿐인 경우",
    "**생산자·소지자 1인**: 해당 물품의 생산자나 소지자가 1인뿐인 경우로서 다른 물품을 제조하게 하거나 구매해서는 사업목적을 달성할 수 없는 경우(시행령 제25조제1항제4호아목)" ],
  [ Topic, "private-contract-justification", "regulation_content",
    "- 견적 비교표를 사유서에 첨부",
    "- 견적 비교표를 사유서에 첨부\n- 1인 견적 수의계약(시행령 제30조제1항제2호)이면 같은 회계연도에 같은 업체와 맺은 계약의 횟수·금액 누계를 기관 단위(본청·소속 행정기관·하부 행정기관·의회사무기구별)로 확인해 사유서에 적는다. #{county}(#{exec_std} 제5장 제3절 2. 다., 2026. 11. 6. 시행). 교육청·공립학교는 교육부 장관이 정하여 관리하는 기준을 따른다." ],

  # ── 질의응답 탭(qa_content) Q1 ──────────────────────────────────────
  [ Topic, "private-contract-justification", "qa_content",
    "국가계약법 기준으로 추정가격 2천만원 이하 물품·용역, 5천만원 이하 공사는 수의계약이 가능합니다. 지방계약법은 기준이 다를 수 있으므로 해당 기관 규정을 확인해야 합니다.",
    "지방계약법 시행령 제25조제1항제5호에 따라 추정가격 2천만원 이하 물품의 제조·구매 또는 용역, 건설공사(전문공사 제외) 4억원 이하·전문공사 2억원 이하·그 밖의 공사 1억6천만원 이하는 수의계약이 가능합니다(청년창업기업·소기업·소상공인 등은 같은 호 다목~바목의 별도 한도). 견적은 2인 이상에게 받는 것이 원칙이고, 추정가격 2천만원 이하(청년창업·여성·장애인기업 등은 5천만원 이하)는 1인 견적도 가능합니다(시행령 제30조제1항제2호). 지방자치단체가 1인 견적으로 같은 업체와 맺는 계약은 같은 회계연도 누계 횟수·금액도 제한됩니다(#{exec_std} 제5장 제3절 2. 다., 2026. 11. 6. 시행)." ],

  # ── 질의응답 탭(qa_content) Q3 ── 시행령 제26조제3항 본문
  [ Topic, "private-contract-justification", "qa_content",
    "2회 이상 유찰 후 수의계약 시에는 최초 입찰 조건과 동일한 조건으로 계약을 체결해야 합니다.",
    "재공고입찰을 할 때 입찰이 성립하지 아니하거나 낙찰자가 없어 수의계약을 하는 경우(지방계약법 시행령 제26조제1항), 보증금과 기한을 제외하고는 최초 입찰에 부칠 때에 정한 가격과 그 밖의 조건을 변경할 수 없습니다(같은 조 제3항 본문)." ],

  # ── 실무 팁(practical_tips) ────────────────────────────────────────
  [ Topic, "private-contract-justification", "practical_tips",
    "추정가격 **5천만원 이하** 공사",
    "공사: 건설공사(전문공사 제외) 추정가격 **4억원 이하**, 전문공사 **2억원 이하**, 그 밖의 공사 **1억6천만원 이하** (시행령 제25조제1항제5호가목)" ],
  [ Topic, "private-contract-justification", "practical_tips",
    "군사 기밀 또는 국가 안보 관련 사업",
    "시험지·비밀문서 인쇄 등 비밀리에 할 필요가 있는 경우 (시행령 제25조제1항제8호아목)" ],
  [ Topic, "private-contract-justification", "practical_tips",
    "수의계약도 2인 이상 견적 징수 원칙 (소액 제외)",
    "수의계약도 2인 이상 견적 징수 원칙 (소액 제외)\n- 1인 견적(추정가격 2천만원 이하 등)은 같은 회계연도·같은 업체 누계 **횟수·금액 제한** 확인 (집행기준 제5장 제3절 2. 다., 2026. 11. 6. 시행)" ],

  # ── FAQ(faqs) 유찰 수의계약 ─────────────────────────────────────────
  [ Topic, "private-contract-justification", "faqs",
    "수의계약 예정금액이 최초 예정가격의 89.745% 이상임을 명시하고, 상대자 선정 방법을 기재해야 합니다. 단순히 '2회 유찰'만 적으면 부족하며, 최초 입찰과 동일한 조건으로 체결해야 합니다.",
    "수의계약 근거(지방계약법 시행령 제26조제1항: 재공고입찰 불성립 또는 낙찰자 없음)와 상대자 선정 방법을 기재해야 합니다. 단순히 '2회 유찰'만 적으면 부족하며, 보증금과 기한을 제외하고는 최초 입찰에 부칠 때에 정한 가격과 그 밖의 조건을 변경할 수 없습니다(같은 조 제3항)." ],

  # ── 지금 해야 할 일(howto_steps) 4단계 ──────────────────────────────
  [ Topic, "private-contract-justification", "howto_steps",
    "분할 의심 시 통합계약 또는 경쟁입찰 전환.",
    "분할 의심 시 통합계약 또는 경쟁입찰 전환. 1인 견적(시행령 제30조제1항제2호)이면 같은 회계연도·같은 업체·같은 기관 단위 누계 횟수·금액도 확인(집행기준 제5장 제3절 2. 다., 2026. 11. 6. 시행)." ],

  # ── 실무기준 카드(rule_content) ─────────────────────────────────────
  [ Topic, "private-contract-justification", "rule_content",
    "## 입찰 및 계약집행기준 (예규 제332호)",
    "## 수의계약 사유서 실무 정리 (#{exec_std} 예규 제395호 참고)" ],
  [ Topic, "private-contract-justification", "rule_content",
    "- 입찰 및 계약집행기준 제○조",
    "- #{exec_std} 제○장 제○절 (해당하는 경우)" ],

  # ── Guide 수의계약 한도액 가이드 ────────────────────────────────────
  [ Guide, "private-contract-limit-guide", "summary",
    "수의계약 금액 한도는 계약 1건의 추정가격 기준이며, 현행 법령에는 동일 업체와의 연간 누계 한도가 없습니다. 기준과 2026. 8. 13. 행정안전부 발표(시행 전)를 안내합니다.",
    "수의계약 금액 한도는 계약 1건의 추정가격 기준입니다. 이와 별도로 지방자치단체의 1인 견적 수의계약은 같은 회계연도·같은 업체 누계 횟수·금액이 제한됩니다(예규 제395호, 2026. 11. 6. 시행)." ],
  [ Guide, "private-contract-limit-guide", "description",
    "현행 법령에는 동일 업체와의 연간 수의계약 누계 한도가 없으며, 동일 업체와의 반복 계약은 분할계약 금지와 특정 업체 편중 관리로 다룹니다. 2026년 8월 13일 행정안전부가 발표한 동일 업체 수의계약 횟수·금액 제한(훈령 개정 확인 전)도 함께 안내합니다.",
    "2026. 11. 6. 시행된 #{exec_std}(행정안전부 예규 제395호)에 따라 1인 견적 수의계약(시행령 제30조제1항제2호)을 같은 회계연도에 같은 업체와 맺는 횟수·금액이 제한됩니다(시·군·구 5회·2억원 이하, 시·도 7회·3억원 이하). 그 밖의 반복 계약은 분할계약 금지와 특정 업체 편중 관리로 다룹니다." ],
  [ Guide, "private-contract-limit-guide", "sections",
    "(「지방자치단체 입찰 및 계약 집행기준」(행정안전부 예규 제372호) 제5장 제3절 2.)",
    "(「지방자치단체 입찰 및 계약 집행기준」(행정안전부 예규 제395호) 제5장 제3절 2. 가.)" ],
  [ Guide, "private-contract-limit-guide", "sections",
    "현행 지방계약법·시행령·시행규칙과 위 집행기준에는 동일 업체와의 연간 수의계약 누계 금액 한도가 없습니다. 위 한도는 모두 계약 1건의 추정가격 기준입니다.",
    "위 금액 한도는 모두 계약 1건의 추정가격 기준입니다. 이와 별도로 지방자치단체가 1인 견적 수의계약(시행령 제30조제1항제2호)을 체결하는 경우 동일 회계연도 내 동일 계약상대자와의 계약 건수와 금액이 제한됩니다(같은 집행기준 제5장 제3절 2. 다., 2026. 11. 6. 시행): #{county}." ],
  [ Guide, "private-contract-limit-guide", "sections",
    "[참고 · 시행 전] 행정안전부는 2026. 8. 13. 동일 업체와의 수의계약을 기초지방자치단체는 연 5회 또는 총 2억원, 광역지방자치단체는 연 7회 또는 3억원까지로 제한하는 대책을 발표했습니다(「지방자치단체 회계관리에 관한 훈령」 개정 추진). 2026. 9. 28. 현재 개정 훈령의 시행은 확인되지 않았으므로, 적용 전에 국가법령정보센터에서 최신 훈령을 확인하세요.",
    "누계 산정(같은 집행기준 제5장 제3절 2. 다.): 본청·소속 행정기관·하부 행정기관·의회사무기구별로 구분하고, 공사·물품·용역 등 계약분야는 구분하지 않고 합산합니다. 추정가격 500만원 미만인 계약은 제한건수에는 넣지 않되 제한금액에는 넣어 누계를 관리합니다. 「지방계약법 시행규칙」 제33조에 해당하는 경우와 추정가격 200만원 미만인 공사 계약에는 적용하지 않습니다. 제한을 넘는 예외가 필요하면 「지방계약법」 제32조에 따른 계약심의위원회 심의를 거칩니다. 교육청·공립학교 등 교육행정기관은 교육부 장관이 정하여 관리하므로 위 지자체 한도를 그대로 적용하지 말고 교육부·관할 교육청 기준을 확인하세요. 부칙에 따라 시행일(2026. 11. 6.) 이후 최초 입찰공고 및 수의계약 안내 공고분부터 적용합니다. 제한금액을 추정가격과 계약금액 중 무엇으로 셀지, 시행 전 계약을 누계에 넣는지는 예규에 명시되어 있지 않으므로 소속 기관 기준을 확인하세요." ],
  [ Guide, "private-contract-limit-guide", "sections",
    "계약시스템(e호조·세출)에서 동일 업체와의 당해 연도 수의계약 내역을 조회합니다.",
    "계약시스템(e호조·세출)에서 동일 업체와의 당해 연도 수의계약 내역을 조회합니다. 1인 견적 수의계약이면 같은 기관 단위의 건수·금액 누계에 이번 계약을 더해 제한 이내인지 확인합니다." ],
  [ Guide, "private-contract-limit-guide", "sections",
    "추정가격이 수의계약 금액 한도를 넘으면 경쟁입찰(일반·제한경쟁)로 진행합니다.",
    "추정가격이 수의계약 금액 한도를 넘으면 경쟁입찰(일반·제한경쟁)로 진행합니다. 1인 견적 누계 제한을 넘으면 그 업체와 1인 견적 수의계약을 더 체결할 수 없으므로 2인 이상 견적 등 다른 계약방법을 검토하고, 예외가 필요하면 계약심의위원회 심의를 거칩니다." ],
  [ Guide, "private-contract-limit-guide", "sections",
    "지방자치단체 입찰 및 계약 집행기준(행정안전부 예규 제372호) 제5장 수의계약 운영요령",
    "지방자치단체 입찰 및 계약 집행기준(행정안전부 예규 제395호) 제5장 수의계약 운영요령" ],
  [ Guide, "private-contract-limit-guide", "sections",
    "[참고 · 시행 전] 행정안전부 2026. 8. 13. 발표 — 동일 업체 수의계약 횟수·금액 제한 (한국경제 보도)",
    "[참고 · 발표 보도] 행정안전부 2026. 8. 13. 발표 — 동일 업체 수의계약 횟수·금액 제한 (한국경제 보도, 시행 기준은 예규 제395호)" ],

  # ── Guide 1인견적 수의계약 가이드 ──────────────────────────────────
  [ Guide, "single-quote-guide", "sections",
    "사업자등록 유효 여부를 확인합니다.",
    "사업자등록 유효 여부를 확인합니다. 같은 회계연도에 그 업체와 맺은 1인 견적 수의계약의 횟수·금액 누계도 확인합니다(2026. 11. 6. 시행)." ],
  [ Guide, "single-quote-guide", "sections",
    "특정 업체와 소액 수의계약을 반복하면 특혜 의혹이 발생할 수 있습니다.",
    "지방자치단체는 같은 회계연도에 같은 업체와 1인 견적 수의계약을 #{county}로만 체결할 수 있습니다(집행기준 제5장 제3절 2. 다., 2026. 11. 6. 시행 · 추정가격 500만원 미만 계약은 횟수에서 빼되 금액에는 넣음 · 넘는 예외는 계약심의위원회 심의 · 교육청·공립학교는 교육부 기준). 한도 안이라도 특정 업체와 반복하면 특혜 의혹이 생길 수 있습니다." ],
  [ Guide, "single-quote-guide", "sections",
    "지방자치단체 입찰 및 계약집행기준 제2장(소액 수의계약)",
    "지방자치단체 입찰 및 계약 집행기준(행정안전부 예규 제395호) 제5장 제3절 2.(1인 견적 수의계약)" ]
]

guide_verification = {
  "private-contract-limit-guide" => {
    "last_verified_at" => Time.zone.local(2026, 12, 8),
    "verification_source" => "법제처 — 지방계약법 시행령 §25①5호·§30①2호(시행 2026.11.24.), 집행기준 예규 제395호(시행 2026.11.6.) 제5장 제3절 2. 가·다(1인 견적 동일업체 연 5회·2억/7회·3억, 교육청은 교육부 기준)·부칙 적용례"
  }
}
guide_verification.each_value do |v|
  raise "[single-quote-limit] verification_source 200자 초과" if v["verification_source"].length > 200
end

count_in = lambda do |value, needle|
  case value
  when String then value.scan(needle).size
  when Array  then value.sum { |v| count_in.call(v, needle) }
  when Hash   then value.values.sum { |v| count_in.call(v, needle) }
  else 0
  end
end

replace_in = lambda do |value, from, to|
  case value
  when String then value.gsub(from) { to }
  when Array  then value.map { |v| replace_in.call(v, from, to) }
  when Hash   then value.transform_values { |v| replace_in.call(v, from, to) }
  else value
  end
end

dry = ENV["DRY_RUN"] == "1"
changes = 0
ActiveRecord::Base.transaction(requires_new: true) do
  edits.group_by { |klass, slug, field, _, _| [ klass, slug, field ] }.each do |(klass, slug, field), list|
    record = klass.find_by(slug: slug)
    raise "[single-quote-limit] record missing: #{klass.name}/#{slug}" unless record

    original = record.read_attribute(field)
    value = original
    list.each do |_, _, _, old, new|
      # 이미 적용됨: new 가 있고 old 가 없거나, new 가 old 를 품는 삽입형 edit
      next if count_in.call(value, new).positive? && (count_in.call(value, old).zero? || new.include?(old))
      raise "[single-quote-limit] fingerprint missing: #{klass.name}/#{slug}/#{field}: #{old[0, 40]}" unless count_in.call(value, old) == 1

      value = replace_in.call(value, old, new)
    end
    next if value == original

    puts "  [single-quote-limit] #{klass.name}/#{slug} fields_to_change=#{field}"
    changes += 1
    record.update_columns(field => value, updated_at: Time.current) unless dry
  end

  guide_verification.each do |slug, fields|
    guide = Guide.find_by(slug: slug)
    raise "[single-quote-limit] record missing: Guide/#{slug}" unless guide

    to_write = fields.reject { |field, v| guide.read_attribute(field) == v }
    next if to_write.empty?

    puts "  [single-quote-limit] Guide/#{slug} fields_to_change=#{to_write.keys.join(',')}"
    changes += to_write.size
    guide.update_columns(to_write.merge("updated_at" => Time.current)) unless dry
  end
end
puts "  [single-quote-limit] #{"DRY_RUN " if dry}changes=#{changes}"
