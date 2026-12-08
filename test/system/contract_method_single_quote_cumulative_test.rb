# frozen_string_literal: true

require "application_system_test_case"

# 2026-12-08 — 1인 견적 수의계약 동일업체 체결제한(행정안전부 예규 제395호 제5장 제3절 2. 다., 2026. 11. 6. 시행).
# 결함: 계약방식 결정기가 금액만 보고 «1인 견적으로 할 수 있습니다» 를 확정했다. 같은 회계연도·같은 업체
# 누계(시·군·구 5회·2억원, 시·도 7회·3억원)를 모르면 확정할 수 없다. 판정 패널은 클라이언트 JS 가 그리므로
# 실제 브라우저로 눌러서 확인한다.
class ContractMethodSingleQuoteCumulativeTest < ApplicationSystemTestCase
  PENDING = "개별 금액 요건 충족 · 동일업체 누적 횟수·금액 확인 필요"

  def determine(scope:, type:, price:, level: nil, prior_count: nil, prior_amount: nil)
    visit "/tools/contract-method"
    find(".scope-option[data-scope='#{scope}']").click
    find(".type-option[data-type='#{type}']").click
    fill_in "estimated-price", with: price
    if level || prior_count || prior_amount
      find("#cumulative-section summary").click
      find(".level-option[data-level='#{level}']").click if level
      fill_in "prior-count", with: prior_count if prior_count
      fill_in "prior-amount", with: prior_amount if prior_amount
    end
    find("#determine-btn").click
    assert_selector "#decision-section", visible: true
  end

  test "누계를 비우면 1인 견적을 확정하지 않고 «누계 확인 필요»로 안내한다" do
    determine(scope: "LOCAL_GOVERNMENT", type: "goods", price: "10000000")

    assert_selector "#decision-quotation", text: PENDING
    assert_no_selector "#decision-quotation", text: "1인 견적으로 할 수 있습니다"
    assert_selector "#decision-cumulative-block", visible: true, text: "5회·2억원"
  end

  test "기존 5회·1억9600만원에 4,999,999원을 더하면 금액 한도(2억원) 초과로 판정한다" do
    determine(scope: "LOCAL_GOVERNMENT", type: "goods", price: "4999999",
              level: "SIGUNGU", prior_count: "5", prior_amount: "196000000")

    assert_selector "#decision-quotation", text: "누계 한도를 넘습니다"
    assert_selector "#decision-cumulative", text: "금액 200,999,999원 > 2억원"
    assert_selector "#decision-cumulative", text: "건수에는 넣지 않고 금액에만"
  end

  test "국·공립학교는 지방자치단체 누계 입력칸을 숨기고 교육부 기준 확인으로 안내한다" do
    determine(scope: "PUBLIC_SCHOOL", type: "goods", price: "10000000")

    assert_no_selector "#cumulative-section", visible: true
    assert_selector "#decision-quotation", text: PENDING
    assert_selector "#decision-cumulative", text: "교육부 장관"
  end

  test "390px 에서 누계 입력칸을 열어도 가로 스크롤이 없다" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit "/tools/contract-method"
    find(".scope-option[data-scope='LOCAL_GOVERNMENT']").click
    find("#cumulative-section summary").click
    assert_selector "#prior-amount", visible: true

    overflow = page.evaluate_script("document.documentElement.scrollWidth - document.documentElement.clientWidth")
    assert_operator overflow, :<=, 0, "390px 에서 가로로 #{overflow}px 넘친다"
  end
end
