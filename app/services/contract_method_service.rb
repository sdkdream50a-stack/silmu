# 계약방식 결정 서비스
# 추정가격과 계약유형에 따라 적정 계약방식을 판단하고 관련 정보를 제공

class ContractMethodService
  # YAML 데이터 로드 (앱 시작 시 1회)
  CONFIG = YAML.load_file(
    Rails.root.join("config", "contract_thresholds.yml"),
    permitted_classes: [ Symbol ],
    symbolize_names: false
  ).freeze

  # 계약방식 기준 (지방계약법 시행령 기준)
  CONTRACT_THRESHOLDS = CONFIG["contract_thresholds"].transform_keys(&:to_sym).transform_values do |v|
    v.merge(
      "thresholds" => v["thresholds"].map { |t| t.transform_keys(&:to_sym) }
    ).transform_keys(&:to_sym)
  end.freeze

  # 특례 조건 (여성기업, 장애인기업, 사회적기업 등)
  SPECIAL_ENTERPRISES = CONFIG["special_enterprises"].transform_keys(&:to_sym).transform_values do |v|
    v.transform_keys(&:to_sym)
  end.freeze

  # 낙찰하한율 참고표 (지방계약법 시행령 제42조, 「지방자치단체 입찰시 낙찰자 결정기준」)
  LOWEST_BID_RATES = CONFIG["lowest_bid_rates"].transform_keys(&:to_sym).transform_values do |v|
    v.merge(
      "rates" => v["rates"].map { |r| r.transform_keys(&:to_sym) }
    ).transform_keys(&:to_sym)
  end.freeze

  # 관련 법령 정보
  RELATED_LAWS = CONFIG["related_laws"].freeze

  # 결론이 난 판정 상태 — 이 밖(정보 부족·검토 필요·범위 밖)에는 절차 안내를 내지 않는다 (전수감사 G-51)
  CONCLUSIVE_STATES = %w[POSSIBLE POSSIBLE_WITH_CONDITIONS COMPETITIVE_PROCEDURE_REQUIRED].freeze
  UNDETERMINED_WARNING = {
    level: "info",
    title: "판정 전에는 절차·서류를 안내하지 않습니다",
    message: "위 «아직 확인되지 않은 것»을 입력하면 수의계약 가능 여부와 필요 서류·주의사항이 함께 표시됩니다."
  }.freeze

  class << self
    # 계약방식 결정
    #
    # 판정의 권위는 ContractDecision::PrivateContractEvaluator(시행령 §25·§30 규칙집)에 있다.
    # 이 메서드가 계속 내는 :result 블록은 서류·경고·팁 같은 **부가 안내**이고,
    # "수의계약이 되는가"라는 결론은 :decision 블록이 소유한다.
    # 둘을 합쳐 놓았을 때 헤드라인은 "수의계약 가능"인데 같은 응답의 작은 글씨는
    # "일반 업체는 2천만원 초과 시 경쟁입찰 대상"이라고 적히는 모순이 실제로 있었다.
    def determine(contract_type:, estimated_price:, special_enterprise: nil,
                  agency_scope: nil, counterparty_type: nil,
                  special_field: false, vulnerable_ratio_met: nil,
                  local_level: nil, prior_count: nil, prior_amount: nil)
      return invalid_result("계약 유형을 선택해주세요.") if contract_type.blank?
      type_sym = contract_type.to_sym
      return invalid_result("유효하지 않은 계약 유형입니다.") unless CONTRACT_THRESHOLDS[type_sym]

      price = estimated_price.to_i
      return invalid_result("추정가격을 입력해주세요.") if price <= 0

      type_info = CONTRACT_THRESHOLDS[type_sym]

      # 해당 금액 구간 찾기
      threshold = type_info[:thresholds].find { |t| price <= t[:max] }

      # 특례기업 적용 여부 확인
      special_info = nil
      if special_enterprise && SPECIAL_ENTERPRISES[special_enterprise.to_sym]
        special_info = SPECIAL_ENTERPRISES[special_enterprise.to_sym]
        if price <= special_info[:threshold] && price > 20_000_000
          # 특례기업은 5천만원까지 1인 수의계약 가능
          threshold = threshold.merge(
            method_detail: "1인 견적 수의계약 (특례)",
            note: "#{special_info[:name]} 특례 적용 (#{format_currency(special_info[:threshold])}원 이하 1인 견적 가능 금액)",
            special_applied: true
          )
        elsif price > special_info[:threshold] && price <= 100_000_000 && [ :goods, :service ].include?(type_sym)
          # 5천만원 초과 ~ 1억원 이하: 특례기업 2인 이상 견적 수의계약 가능
          threshold = threshold.merge(
            note: "#{special_info[:name]} 해당 시 수의계약 가능 (#{format_currency(price)}원, 2인 이상 견적 필수)",
            special_applied: true
          )
        end
      end

      decision = ContractDecision::PrivateContractEvaluator.call(
        agency_scope: agency_scope,
        contract_type: contract_type,
        estimated_price: price,
        counterparty_type: counterparty_type.presence || legacy_counterparty(special_enterprise),
        special_field: special_field,
        vulnerable_ratio_met: vulnerable_ratio_met,
        local_level: local_level, prior_count: prior_count, prior_amount: prior_amount
      ).to_h

      # 판정이 경쟁입찰인데 금액 구간표가 수의계약 구간이면(예: 일반 업체 물품 3천만원)
      # 부제·근거·서류·경고·팁까지 수의계약용이 나와 결론과 모순된다.
      # 판정 결론에 맞는 입찰 구간을 부가 안내의 출처로 쓴다(판정 규칙은 건드리지 않는다).
      display = threshold
      if decision[:state] == "COMPETITIVE_PROCEDURE_REQUIRED" && threshold[:method] != "입찰"
        display = type_info[:thresholds].find { |t| t[:method] == "입찰" }.merge(note: nil)
      end

      # 판정이 확정되지 않은 상태(정보 부족·검토 필요·범위 밖)에서 금액 구간표의 수의계약 서류·경고·팁을 내면
      # 사용자는 "수의계약으로 진행하면 된다"로 읽는다(전수감사 G-51). 결론이 없으면 절차 안내도 내지 않는다.
      conclusive = CONCLUSIVE_STATES.include?(decision[:state])
      display = { method: "", documents: [], note: nil, special_condition: nil, special_applied: false, basis: nil } unless conclusive

      {
        success: true,
        decision: decision,
        contract_type: {
          key: type_sym,
          name: threshold[:type_display_name] || type_info[:name],
          icon: type_info[:icon]
        },
        estimated_price: price,
        formatted_price: format_currency(price),
        # 결론 문구는 판정 결과에서만 나온다. 여기서 금액 구간표를 그대로 읽어
        # "수의계약"이라고 적으면 판정이 "정보 부족"인데 화면은 확정으로 보인다.
        result: {
          method: legacy_method_for(decision, threshold),
          method_detail: legacy_detail_for(decision, threshold),
          basis: basis_for(decision, display),
          note: display[:note],
          special_condition: display[:special_condition],
          documents: documents_for(decision, display[:documents]),
          special_applied: display[:special_applied] || false,
          agency_scope_label: ContractDecision::RuleSet.current.agency_scope(agency_scope)&.dig("label"),
          counterparty_label: ContractDecision::RuleSet.current.counterparty(decision.dig(:input, :counterparty_type))&.dig("label")
        },
        special_enterprise: special_info,
        lowest_bid_rate: conclusive ? calculate_lowest_bid_rate(type_sym, price, display[:method]) : nil,
        related_laws: RELATED_LAWS,
        warnings: conclusive ? cumulative_limit_warnings(decision) + generate_warnings(type_sym, price, display[:method]) : [ UNDETERMINED_WARNING ],
        tips: conclusive ? generate_tips(type_sym, price, display[:method]) : []
      }
    end

    # 계약 유형 목록 조회
    def contract_types
      CONTRACT_THRESHOLDS.map do |key, value|
        {
          key: key,
          name: value[:name],
          icon: value[:icon]
        }
      end
    end

    # 특례기업 목록 조회
    def special_enterprises
      SPECIAL_ENTERPRISES.map do |key, value|
        { key: key, name: value[:name] }
      end
    end

    # 금액 구간별 계약방식 표 조회
    def threshold_table(contract_type)
      type_sym = contract_type.to_sym
      return nil unless CONTRACT_THRESHOLDS[type_sym]

      type_info = CONTRACT_THRESHOLDS[type_sym]
      type_info[:thresholds].map do |t|
        {
          max: t[:max] == Float::INFINITY ? "초과" : format_currency(t[:max]),
          method: t[:method],
          method_detail: t[:method_detail]
        }
      end
    end

    private

    # 구 special_enterprise 키를 §25 어휘로 옮긴다.
    # `cooperative`(일반 협동조합)는 시행령 제25조제1항제5호바목 4)의 대상이 아니다
    # (그 조항은 협동조합 기본법 제2조제3호 '사회적협동조합'을 가리킨다).
    # 옮길 곳이 없으므로 nil 을 돌려주고 판정은 상대방 미상으로 간다 — 없는 자격을
    # 있다고 안내하느니 묻는 편이 낫다.
    LEGACY_COUNTERPARTY = {
      "women" => "WOMEN", "disabled" => "DISABLED", "social" => "SOCIAL_ENTERPRISE",
      "social_cooperative" => "SOCIAL_COOPERATIVE", "village" => "VILLAGE",
      "self_support" => "SELF_SUPPORT"
    }.freeze

    def legacy_counterparty(key) = LEGACY_COUNTERPARTY[key.to_s]

    # 판정 상태를 기존 어휘("수의계약"·"소액수의계약"·"입찰")로 옮긴다.
    # 판정할 수 없는 상태에는 기존 어휘가 없으므로 "확인 필요"를 쓴다 —
    # 셋 중 하나를 억지로 고르면 그게 곧 근거 없는 단정이다.
    UNDETERMINED_METHOD = "확인 필요"

    def legacy_method_for(decision, threshold)
      case decision[:state]
      when "POSSIBLE", "POSSIBLE_WITH_CONDITIONS"
        threshold[:method]
      when "COMPETITIVE_PROCEDURE_REQUIRED"
        "입찰"
      else
        UNDETERMINED_METHOD
      end
    end

    def legacy_detail_for(decision, threshold)
      case decision[:state]
      when "POSSIBLE", "POSSIBLE_WITH_CONDITIONS"
        decision.dig(:quotation, :label).presence || threshold[:method_detail]
      when "COMPETITIVE_PROCEDURE_REQUIRED"
        "경쟁입찰"
      else
        decision[:headline]
      end
    end

    # 서류 목록의 견적 문구는 판정의 견적 요건(시행령 §30①)을 따른다. 구간표는 일반 업체 기준이라
    # 1인 견적이 허용되는 상대방에게도 "견적서(2인이상)"를 내던 모순이 있었다(전수감사 G-51).
    def documents_for(decision, documents)
      docs = Array(documents)
      case decision.dig(:quotation, :requirement)
      when "SINGLE_ALLOWED"
        # 동일업체 누계를 확인하지 않았으면 1인 견적을 확정 서류로 적지 않는다(예규 제395호 제5장 제3절 2. 다.).
        if %w[UNVERIFIED DELEGATED_TO_EDUCATION].include?(decision.dig(:cumulative_limit, :status))
          docs.map { |d| [ "견적서", "견적서(2인이상)" ].include?(d) ? SINGLE_QUOTE_PENDING_DOC : d } - [ "견적비교표" ]
        else
          docs.map { |d| d == "견적서(2인이상)" ? "견적서(1인 견적 가능)" : d } - [ "견적비교표" ]
        end
      when "TWO_OR_MORE"
        docs.map { |d| d == "견적서" ? "견적서(2인이상)" : d }
      else
        docs
      end
    end

    SINGLE_QUOTE_PENDING_DOC = "견적서(1인 견적은 동일업체 누계 확인 후)"

    # 1인 견적 동일업체 누계 결과를 경고로 올린다. 결론이 없거나(미확인) 한도를 넘으면 사용자가 먼저 봐야 한다.
    def cumulative_limit_warnings(decision)
      limit = decision[:cumulative_limit]
      return [] unless limit

      case limit[:status]
      when "EXCEEDS_LIMIT"
        [ { level: "warning", title: "동일업체 1인 견적 수의계약 누계 한도 초과",
            message: "이번 계약을 더하면 같은 업체와의 1인 견적 수의계약 누계 한도를 넘습니다. 계약심의위원회 심의로 예외를 허용받지 않으면 이 업체와는 1인 견적으로 계약할 수 없습니다(2인 이상 견적이 원칙).", link: nil } ]
      when "UNVERIFIED"
        [ { level: "warning", title: "동일업체 1인 견적 누계 확인 필요",
            message: "같은 회계연도·같은 기관 단위에서 이 업체와 이미 맺은 1인 견적 수의계약 건수·금액을 확인하기 전에는 1인 견적을 확정하지 마세요.", link: nil } ]
      when "DELEGATED_TO_EDUCATION"
        [ { level: "warning", title: "교육청·학교 1인 견적 체결제한 기준 확인 필요",
            message: "교육청·공립학교의 동일업체 1인 견적 체결제한은 교육부 장관이 정합니다. 지방자치단체 한도를 그대로 쓰지 말고 교육부·관할 교육청 기준을 확인하세요.", link: nil } ]
      else
        []
      end
    end

    # 법령 근거는 판정이 인용한 조항을 그대로 보여준다. 판정이 근거를 내지 않는 상태(정보 부족 등)만 구간표 값을 쓴다.
    def basis_for(decision, display)
      cited = Array(decision[:legal_basis]).map { |b| [ b[:short], b[:locator] ].compact.join(" ") }.reject(&:blank?)
      cited.any? ? cited.join(", ") : display[:basis]
    end

    def format_currency(amount)
      return "무제한" if amount == Float::INFINITY
      amount.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
    end

    def invalid_result(message)
      { success: false, error: message }
    end

    def calculate_lowest_bid_rate(type, price, method)
      # 입찰이 아니면 낙찰하한율 없음
      return nil unless method == "입찰"

      rates_info, rate_data = lowest_bid_rate_for(type, price)

      # 단일 참고값이 없는 구간(물품·용역, 300억 이상 공사) — 숫자를 만들지 않고 공고문 확인으로 안내한다.
      if rate_data.nil? || rate_data[:rate].nil?
        return {
          category: rates_info[:name],
          rate: "공고문 확인",
          detail: rate_data ? rate_data[:detail] : "계약 종류·금액구간별로 다름",
          note: "낙찰하한율은 입찰공고문에서 확인하세요"
        }
      end

      {
        category: rates_info[:name],
        rate: rate_data[:rate],
        detail: rate_data[:detail],
        note: "적격심사 참고 낙찰하한율 — 실제 값은 입찰공고문 기준"
      }
    end

    def lowest_bid_rate_for(type, price)
      category = [ :construction_general, :construction_special, :construction_etc ].include?(type) ? :construction : :goods_service
      rates_info = LOWEST_BID_RATES[category]
      [ rates_info, rates_info[:rates].find { |r| price >= r[:min] && price < r[:max] } ]
    end

    def generate_warnings(type, price, method)
      warnings = []

      # 수의계약 체결 제한 확인 경고
      if method.include?("수의계약")
        warnings << {
          level: "warning",
          title: "수의계약 체결 제한 여부 확인",
          message: "계약상대자가 수의계약 배제사유에 해당하는지 반드시 확인하세요. 체결제한확인서를 징구하고 나라장터(G2B)에서 부정당업자 제재현황을 조회해야 합니다.",
          link: "https://www.g2b.go.kr"
        }
      end

      # 낙찰하한율 안내 (입찰인 경우)
      if method == "입찰"
        rates_info, rate_data = lowest_bid_rate_for(type, price)

        if rate_data && rate_data[:rate]
          warnings << {
            level: "info",
            title: "낙찰하한율 참고 — #{rate_data[:rate]}",
            message: "#{rates_info[:name]} #{rate_data[:detail]}의 적격심사 낙찰하한율 참고값은 예정가격의 #{rate_data[:rate]}입니다. 이 비율 미만 입찰자는 낙찰자로 결정되지 않으며, 실제 비율은 입찰공고문을 따릅니다. (지방계약법 시행령 제42조, 「지방자치단체 입찰시 낙찰자 결정기준」)",
            link: nil
          }
        else
          warnings << {
            level: "info",
            title: "낙찰하한율 — 입찰공고문 확인",
            message: "#{rates_info[:name]} #{rate_data ? rate_data[:detail] : ''} 입찰의 낙찰하한율은 계약 종류·금액구간·낙찰자 결정방법에 따라 달라 단일 값으로 안내하지 않습니다. 입찰공고문의 값을 확인하세요.".squeeze(" "),
            link: nil
          }
        end
      end

      # G2B 전자견적 의무 안내 (2천만원 초과 수의계약)
      if method.include?("수의계약") && price > 20_000_000
        warnings << {
          level: "info",
          title: "G2B 전자견적 필수",
          message: "추정가격 2천만원 초과 수의계약 시 나라장터(G2B) 전자견적을 통해 견적서를 접수해야 합니다. (지방계약법 시행령 제30조 — 지정정보처리장치 이용 견적서 제출, 행정안전부 예규)",
          link: "https://www.g2b.go.kr"
        }
      end

      # 중소기업 경쟁제품 확인 경고
      if price > 50_000_000 && [ :goods, :service ].include?(type)
        warnings << {
          level: "warning",
          title: "중소기업 경쟁제품 확인 필요",
          message: "추정가격 5천만원 초과 시 중소기업자간 경쟁제품 해당 여부를 반드시 확인하세요.",
          link: "https://www.smpp.go.kr"
        }
      end

      # 건설업 등록 확인 경고
      if [ :construction_general, :construction_special, :construction_etc ].include?(type) && price > 50_000_000
        warnings << {
          level: "warning",
          title: "건설업 등록 확인 필요",
          message: "경미한 건설공사 범위를 초과하면 해당 건설업 등록업체만 참여 가능합니다. (건설산업기본법 시행령 제8조)",
          link: "https://www.kiscon.net"
        }
      end

      # 전자입찰(지정정보처리장치) 안내 — 지방계약법 시행령 §39 ①항
      # 입찰서 제출은 임계금액 없이 지정정보처리장치 이용 의무
      if method == "입찰"
        warnings << {
          level: "info",
          title: "전자입찰(지정정보처리장치) 필수",
          message: "입찰 대상 계약은 나라장터(G2B) 또는 학교장터(S2B) 등 지정정보처리장치를 이용한 입찰서 제출이 의무입니다. (지방계약법 시행령 제39조제1항)",
          link: "https://www.g2b.go.kr"
        }
      end

      # 유찰→수의 전환 안내 (입찰 대상인 경우)
      if method == "입찰"
        warnings << {
          level: "info",
          title: "유찰 시 수의계약 전환 가능",
          message: "2회 유찰(재공고 포함) 시 수의계약으로 전환할 수 있습니다. 이 경우 최초 입찰에 부친 내용과 동일한 조건이어야 하며, 예정가격 이내로 계약해야 합니다. (지방계약법 시행령 제26조제1항)"
        }
      end

      warnings
    end

    def generate_tips(type, price, method)
      tips = []

      if method.include?("수의계약")
        tips << "수의계약 체결 전 배제사유 확인: 체결제한확인서를 징구하고 G2B에서 부정당업자 제재현황을 조회하세요."
        tips << "견적서 접수 시 유효기간과 인감(직인) 날인 여부를 반드시 확인하세요."
        tips << "수의계약 시에도 2개 이상의 견적을 받아 비교하면 예산 절감 효과가 있습니다."
        # 근거 없던 «연속 3회» 안내를 원문 기준으로 바꿨다 — 행정안전부 예규 제395호 제5장 제3절 2. 다.(2026.11.6 시행).
        tips << "지방자치단체의 1인 견적 수의계약은 같은 회계연도에 같은 업체와 맺는 건수·금액에 한도가 있습니다(행정안전부 예규 제395호 제5장 제3절 2. 다., 2026.11.6 시행). 교육청·공립학교는 교육부 장관이 정하는 기준을 따릅니다."
        if price <= 20_000_000
          tips << "추정가격 2천만원 이하 수의계약은 예정가격 작성을 생략할 수 있습니다. (시행령 제9조)"
        end
        if price > 20_000_000
          tips << "추정가격 2천만원 초과 수의계약은 G2B 전자견적을 통해 견적서를 접수해야 합니다. (지방계약법 시행령 제30조)"
        end
      end

      if method.include?("입찰")
        tips << "입찰공고 기간은 최소 7일 이상 확보해야 합니다. (긴급 시 5일)"
        tips << "낙찰하한율 미만으로 입찰하면 무효 처리되므로, 예정가격 대비 적정 입찰가를 산정하세요."
        tips << "적격심사 또는 최저가낙찰제 적용 여부를 공고문에서 반드시 확인하세요."
        tips << "2회 유찰 시 수의계약 전환이 가능합니다. (지방계약법 시행령 제26조제1항)"
      end

      if [ :goods, :service ].include?(type)
        tips << "조달청 나라장터 종합쇼핑몰에서 동일 품목 가격을 비교해보세요."
      end

      tips << "분할계약(쪼개기) 금지: 동일 목적의 계약을 나누어 수의계약 범위에 맞추는 것은 감사 지적 대상입니다."

      tips
    end
  end
end
