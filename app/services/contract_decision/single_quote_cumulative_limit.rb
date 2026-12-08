# frozen_string_literal: true

module ContractDecision
  # 1인 견적 수의계약 체결제한 — 행정안전부 예규 제395호 제5장 제3절 2. 다. (2026-11-06 시행)
  #
  # 지방자치단체가 시행령 제30조제1항제2호(금액기준 1인 견적)로 수의계약을 하려면
  # 같은 회계연도·같은 계약상대자와의 계약이 기관 단위별 건수·금액 한도 안이어야 한다.
  #
  # 이 도구는 기관의 계약대장을 모른다. 그래서:
  #   · 누계를 입력받지 않으면 결론을 내지 않는다 — "개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요"
  #   · 교육행정기관은 교육부 장관이 정하도록 위임돼 있어(6)) 지방자치단체 한도를 대입하지 않는다
  #   · 원문에 없는 것(금액을 추정가격·계약금액 중 무엇으로 셀지, 시행 전 계약 포함 여부)은 숫자를 만들지 않는다
  # 한도·제외·건수 규칙은 전부 규칙집(single_quote_cumulative_limit)에서 온다.
  class SingleQuoteCumulativeLimit
    STATUSES = %w[EXCLUDED DELEGATED_TO_EDUCATION UNVERIFIED WITHIN_LIMIT EXCEEDS_LIMIT].freeze
    PENDING_LABEL = "개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요"
    # 이번 계약은 추정가격으로 더한다. 예규는 제한금액을 무엇으로 셀지 정하지 않았다(원문 미명시).
    AMOUNT_BASIS_CAVEAT = "이번 계약 금액은 추정가격으로 더했습니다 — 예규는 제한금액을 추정가격·계약금액 중 무엇으로 셀지 정하지 않았으니, 한도에 가까우면 소속 기관 기준을 확인하세요."

    Result = Struct.new(
      :status, :headline, :level, :counts_toward_count, :prior_count, :prior_amount,
      :projected_count, :projected_amount, :exceeded, :missing_inputs,
      :legal_basis, :notes, :next_actions, keyword_init: true
    ) do
      def to_h
        { status: status, headline: headline, level: level, counts_toward_count: counts_toward_count,
          prior_count: prior_count, prior_amount: prior_amount,
          projected_count: projected_count, projected_amount: projected_amount,
          exceeded: exceeded, missing_inputs: missing_inputs,
          legal_basis: legal_basis, notes: notes, next_actions: next_actions }
      end
    end

    def self.call(**kwargs) = new(**kwargs).call

    def initialize(rules:, agency_scope:, contract_type:, price:, quotation:,
                   local_level: nil, prior_count: nil, prior_amount: nil)
      @rules         = rules
      @cfg           = rules.single_quote_cumulative_limit
      @agency_scope  = agency_scope.to_s
      @contract_type = contract_type.to_s
      @price         = price
      @quotation     = quotation
      @local_level   = local_level.presence&.to_s
      @prior_count   = non_negative_integer(prior_count)
      @prior_amount  = non_negative_integer(prior_amount)
    end

    # 이 제한이 걸리지 않는 판정이면 nil.
    def call
      return nil unless targeted_quotation?
      return delegated if Array(@cfg.dig("education_delegation", "agency_scope")).include?(@agency_scope)
      return nil unless Array(@cfg["agency_scope"]).include?(@agency_scope)
      return nil unless Array(@cfg["contract_types"]).include?(@contract_type)

      exclusion = matching_exclusion
      return excluded(exclusion) if exclusion

      evaluate
    end

    WITHIN_LABEL   = "1인 견적으로 할 수 있습니다 (입력한 동일업체 누계로는 한도 이내)"
    EXCEEDS_LABEL  = "이 업체와는 1인 견적 수의계약 누계 한도를 넘습니다 — 2인 이상 견적이 원칙입니다 (계약심의위원회 심의로 예외를 허용받은 경우 제외)"

    # 판정의 견적 요건을 누계 결과에 맞춘다. 결론이 없으면 1인 견적을 확정하지 않는다.
    # 누계의 자세한 설명은 판정의 cumulative_limit 블록이 낸다(여기서 되풀이하지 않는다).
    def self.adjust_quotation(quotation, result, rules:, contract_type:, price:)
      return quotation if result.nil?

      case result.status
      when "EXCLUDED"
        with(quotation, notes: quotation.notes + [ result.headline ])
      when "UNVERIFIED", "DELEGATED_TO_EDUCATION"
        with(quotation, label: PENDING_LABEL)
      when "WITHIN_LIMIT"
        with(quotation, label: WITHIN_LABEL)
      when "EXCEEDS_LIMIT"
        base = QuotationRequirement.new(rules: rules, contract_type: contract_type, price: price, counterparty: nil).two_or_more
        cfg = rules.single_quote_cumulative_limit
        with(base,
             label: EXCEEDS_LABEL,
             legal_basis: [ rules.citation(cfg["authority_source"], cfg["levels_locator"], quote: cfg["levels_quote"]) ] + base.legal_basis)
      else
        quotation
      end
    end

    def self.with(quotation, **changes)
      QuotationRequirement::Result.new(**quotation.to_h.merge(changes))
    end
    private_class_method :with

    private

    attr_reader :cfg

    def targeted_quotation?
      @quotation &&
        @quotation.requirement == "SINGLE_ALLOWED" &&
        Array(cfg["applies_to_quotation_rules"]).include?(@quotation.rule_id)
    end

    def matching_exclusion
      Array(cfg["exclusions"]).find do |ex|
        next false unless ex["max_amount_exclusive"]
        next false unless Array(ex["contract_types"]).include?(@contract_type)

        @price < ex["max_amount_exclusive"]
      end
    end

    def excluded(ex)
      Result.new(
        status: "EXCLUDED",
        headline: "동일업체 누계 한도(#{short} #{cfg['source_locator']})는 적용되지 않습니다 — #{ex['matched_label'] || ex['label']} (#{ex['source_locator']})",
        level: nil, counts_toward_count: false, prior_count: nil, prior_amount: nil,
        projected_count: nil, projected_amount: nil, exceeded: [], missing_inputs: [],
        legal_basis: [ cite(ex["source_locator"], ex["label"]) ],
        notes: [], next_actions: []
      )
    end

    def delegated
      d = cfg["education_delegation"]
      Result.new(
        status: "DELEGATED_TO_EDUCATION",
        headline: "교육청·공립학교의 동일업체 1인 견적 누계 제한은 교육부 장관이 정합니다(#{short} #{d['source_locator']}). 지방자치단체 한도(5회·2억원 등)를 그대로 쓰지 말고 교육부·관할 교육청 기준을 확인하세요 — 이 도구는 그 기준을 확인하지 못했습니다(미확인).",
        level: nil, counts_toward_count: nil, prior_count: nil, prior_amount: nil,
        projected_count: nil, projected_amount: nil, exceeded: [], missing_inputs: [],
        legal_basis: [ cite(d["source_locator"], d["quote"]) ],
        notes: [],
        next_actions: [ "교육부 및 관할 교육청의 1인 견적 수의계약 체결제한 기준(건수·금액·집계 단위)을 확인하세요." ]
      )
    end

    def evaluate
      level = level_view
      counts = @price >= cfg.dig("counting", "count_exempt_below")
      projected_count = @prior_count && (@prior_count + (counts ? 1 : 0))
      projected_amount = @prior_amount && (@prior_amount + @price)

      exceeded = []
      if level
        exceeded << "COUNT" if projected_count && projected_count > level[:max_count]
        exceeded << "AMOUNT" if projected_amount && projected_amount > level[:max_amount]
      end
      missing = missing_inputs(level)

      status =
        if exceeded.any? then "EXCEEDS_LIMIT"
        elsif missing.empty? then "WITHIN_LIMIT"
        else "UNVERIFIED"
        end

      Result.new(
        status: status,
        headline: headline_for(status, level, counts, projected_count, projected_amount, exceeded),
        level: level, counts_toward_count: counts,
        prior_count: @prior_count, prior_amount: @prior_amount,
        projected_count: projected_count, projected_amount: projected_amount,
        exceeded: exceeded, missing_inputs: missing,
        legal_basis: [ cite(cfg["source_locator"], cfg["quote"]),
                       cite(cfg["levels_locator"], cfg["levels_quote"]),
                       cite(cfg.dig("counting", "source_locator"), cfg.dig("counting", "quote")) ],
        notes: common_notes(counts),
        next_actions: next_actions_for(status)
      )
    end

    def level_view
      lv = cfg["levels"][@local_level] if @local_level
      return nil unless lv

      { key: @local_level, label: lv["label"], max_count: lv["max_count"], max_amount: lv["max_amount"] }
    end

    def missing_inputs(level)
      out = []
      out << { factor: "LOCAL_LEVEL", detail: "기관 구분(#{level_labels})을 고르면 그 한도와 대조합니다." } if level.nil?
      out << { factor: "PRIOR_COUNT", detail: "올해(같은 회계연도) 같은 기관 단위에서 이 업체와 이미 맺은 1인 견적 수의계약 건수를 입력하세요. 추정가격 500만원 미만 건은 건수에서 뺍니다." } if @prior_count.nil?
      out << { factor: "PRIOR_AMOUNT", detail: "같은 기준으로 이미 맺은 계약 금액 합계(500만원 미만 건 포함)를 입력하세요." } if @prior_amount.nil?
      out
    end

    def headline_for(status, level, counts, projected_count, projected_amount, exceeded)
      count_part = counts ? "이번 계약은 건수에 1건 들어갑니다" : "이번 계약은 추정가격 500만원 미만이라 건수에는 넣지 않고 금액에만 넣습니다"
      case status
      when "UNVERIFIED"
        limits = level ? "#{level[:label]} 한도 #{level[:max_count]}회·#{won(level[:max_amount])} 이하" : level_limits
        "#{PENDING_LABEL} — 같은 회계연도·같은 업체·같은 기관 단위 누계가 #{limits}여야 1인 견적으로 할 수 있습니다. #{count_part}."
      when "WITHIN_LIMIT"
        "입력한 누계로는 한도 이내입니다 — 이번 계약 포함 #{projected_count}회·#{won(projected_amount)} (#{level[:label]} 한도 #{level[:max_count]}회·#{won(level[:max_amount])} 이하). #{count_part}. #{AMOUNT_BASIS_CAVEAT}"
      when "EXCEEDS_LIMIT"
        parts = []
        parts << "건수 #{projected_count}회 > #{level[:max_count]}회" if exceeded.include?("COUNT")
        parts << "금액 #{won(projected_amount)} > #{won(level[:max_amount])}" if exceeded.include?("AMOUNT")
        caveat = exceeded == [ "AMOUNT" ] ? " #{AMOUNT_BASIS_CAVEAT}" : ""
        "이번 계약을 더하면 #{level[:label]} 한도를 넘습니다 — #{parts.join(', ')}. #{count_part}.#{caveat}"
      end
    end

    def common_notes(counts)
      ex = Array(cfg["exclusions"]).find { |e| e["ground_id"].to_s.end_with?("R33") }
      [
        "건수·금액은 지방자치단체의 본청·소속 행정기관·하부 행정기관·의회사무기구별로 따로 세고, 공사·물품·용역은 합쳐서 셉니다 (#{short} #{cfg.dig('counting', 'source_locator')}).",
        "추정가격 500만원 미만 계약은 건수에는 넣지 않고 금액에는 넣습니다.",
        ("이 제한을 적용하지 않는 계약: #{ex['label']} (#{ex['source_locator']})." if ex),
        "한도를 넘는 예외는 계약심의위원회 심의(지방계약법 제32조)를 거쳐야 하고, 허용한 사항은 홈페이지에 공개하고 분기별로 보고합니다 (#{short} #{cfg.dig('exception_review', 'source_locator')}).",
        "#{cfg['effective_from']} 시행 — #{cfg.dig('transition', 'quote')} (#{cfg.dig('transition', 'source_locator')})"
      ].compact + Array(cfg["unspecified"])
    end

    def next_actions_for(status)
      case status
      when "UNVERIFIED"
        [ "계약대장에서 같은 회계연도·같은 기관 단위의 이 업체 1인 견적 수의계약 건수와 금액 합계를 확인하세요." ]
      when "EXCEEDS_LIMIT"
        [ "이 업체와 1인 견적으로 계약하려면 계약심의위원회 심의로 예외를 허용받아야 합니다.",
          "심의를 거치지 않으면 이 업체와는 금액기준 1인 견적(시행령 제30조제1항제2호)으로 계약할 수 없고, 같은 조 본문의 2인 이상 견적이 원칙입니다.",
          "같은 업체와 2인 이상 견적으로 맺은 계약을 이 누계에 넣는지는 예규에 적혀 있지 않습니다 — 소속 기관 계약 부서 기준을 확인하세요." ]
      else
        [ "누계 근거(계약대장 조회 결과)를 계약서류에 남기세요." ]
      end
    end

    def level_labels = cfg["levels"].values.map { |l| l["label"] }.join(" / ")

    def level_limits
      cfg["levels"].values.map { |l| "#{l['label']} #{l['max_count']}회·#{won(l['max_amount'])}" }.join(", ") + " 이하"
    end

    def cite(locator, quote) = @rules.citation(cfg["authority_source"], locator, quote: quote)

    def short = @rules.source(cfg["authority_source"])["short"]

    def non_negative_integer(v)
      return nil if v.nil?
      return (v >= 0 ? v : nil) if v.is_a?(Integer)

      s = v.to_s.strip
      return nil if s.empty?

      digits = s.delete(",")
      digits.match?(/\A\d+\z/) ? digits.to_i : nil
    end

    def won(n)
      return "#{n / 100_000_000}억원" if (n % 100_000_000).zero?

      "#{n.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}원"
    end
  end
end
