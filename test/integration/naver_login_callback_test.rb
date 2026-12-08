# frozen_string_literal: true

require "test_helper"

# 네이버 로그인 콜백 — 네이버에서 돌아온 뒤 실무.kr 회원 처리.
# 2026-12-08 운영: 이메일로 이미 가입한 회원이 네이버로 로그인하면 «네이버 계정 연동에 문제가 발생했습니다» 와 함께
# 회원가입 화면으로 튕겼다. 같은 이메일로 새 회원을 만들려다 이메일 중복 검사에 걸린 것.
# 이메일만 보고 기존 회원에 자동 연결하지 않는다(그 이메일의 진짜 주인인지 이 단계에선 모름) —
# 이메일로 로그인한 뒤 마이페이지에서 직접 연결하게 한다.
class NaverLoginCallbackTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  CALLBACK = "/users/auth/naver/callback"

  setup do
    # 세션 쿠키 도메인이 .silmu.kr 이라 기본 시험 호스트(www.example.com)에선 로그인 세션이 안 남는다.
    host! "silmu.kr"
    @omniauth_test_mode_was = OmniAuth.config.test_mode
    OmniAuth.config.test_mode = true
    Rails.application.env_config["devise.mapping"] = Devise.mappings[:user]
  end

  teardown do
    OmniAuth.config.test_mode = @omniauth_test_mode_was
    OmniAuth.config.mock_auth.delete(:naver)
    Rails.application.env_config.delete("devise.mapping")
    Rails.application.env_config.delete("omniauth.auth")
  end

  # 시험 환경엔 네이버 앱 키가 없어 네이버 전략이 안 올라온다 — 콜백 요청에 인증 결과를 직접 싣는다.
  def naver_returns(uid:, email:, name: "합성 이름")
    auth = OmniAuth::AuthHash.new(
      provider: "naver", uid: uid,
      info: { email: email, name: name, nickname: "합성" },
      credentials: { token: "synthetic-token", expires: true }
    )
    OmniAuth.config.mock_auth[:naver] = auth
    Rails.application.env_config["omniauth.auth"] = auth
  end

  def email_member(email)
    User.create!(email: email, password: "synthetic-password-123")
  end

  def signed_in?
    get "/mypage"
    response.successful?
  end

  test "처음 오는 네이버 회원은 새 회원으로 만들고 로그인시킨다" do
    naver_returns(uid: "synthetic-naver-1", email: "synthetic-new@example.com")

    assert_difference -> { User.count }, 1 do
      get CALLBACK
    end
    user = User.find_by!(provider: "naver", uid: "synthetic-naver-1")
    assert_equal "synthetic-new@example.com", user.email
    assert_response :redirect
    assert signed_in?
  end

  test "같은 이메일로 가입한 회원이 있으면 새 회원을 만들지 않고 로그인 화면에서 연결 방법을 알려 준다" do
    member = email_member("synthetic-member@example.com")
    naver_returns(uid: "synthetic-naver-2", email: "Synthetic-Member@Example.com")

    assert_no_difference -> { User.count } do
      get CALLBACK
    end
    assert_redirected_to new_user_session_path
    assert_match "마이페이지", flash[:alert]
    assert_match "네이버 계정 연결", flash[:alert]
    assert_nil member.reload.provider, "이메일만 보고 기존 회원에 자동 연결하지 않는다"
    assert_not signed_in?
  end

  test "로그인한 회원이 네이버로 돌아오면 그 회원에 네이버 계정을 연결하고, 다음부터 네이버로 로그인된다" do
    member = email_member("synthetic-member@example.com")
    sign_in member
    naver_returns(uid: "synthetic-naver-3", email: "synthetic-member@example.com")

    assert_no_difference -> { User.count } do
      get CALLBACK
    end
    assert_redirected_to mypage_path
    assert_match "연결했습니다", flash[:notice]
    member.reload
    assert_equal [ "naver", "synthetic-naver-3" ], [ member.provider, member.uid ]

    sign_out :user
    assert_not signed_in?
    get CALLBACK
    assert signed_in?, "연결한 네이버 계정으로 로그인된다"
  end

  test "다른 회원에 이미 연결된 네이버 계정은 연결하지 않는다" do
    other = email_member("synthetic-other@example.com")
    other.update!(provider: "naver", uid: "synthetic-naver-4")
    member = email_member("synthetic-member@example.com")
    sign_in member
    naver_returns(uid: "synthetic-naver-4", email: "synthetic-other@example.com")

    get CALLBACK
    assert_redirected_to mypage_path
    assert_match "다른 회원", flash[:alert]
    assert_nil member.reload.provider
    assert_equal "synthetic-naver-4", other.reload.uid
  end

  test "이미 다른 네이버 계정이 연결된 회원은 덮어쓰지 않는다" do
    member = email_member("synthetic-member@example.com")
    member.update!(provider: "naver", uid: "synthetic-naver-5")
    sign_in member
    naver_returns(uid: "synthetic-naver-6", email: "synthetic-member@example.com")

    get CALLBACK
    assert_redirected_to mypage_path
    assert flash[:alert].present?
    assert_equal "synthetic-naver-5", member.reload.uid
  end

  test "이미 연결된 네이버 계정으로 다시 연결하면 그대로 둔다" do
    member = email_member("synthetic-member@example.com")
    member.update!(provider: "naver", uid: "synthetic-naver-7")
    sign_in member
    naver_returns(uid: "synthetic-naver-7", email: "synthetic-member@example.com")

    get CALLBACK
    assert_redirected_to mypage_path
    assert_match "이미", flash[:notice]
    assert_equal "synthetic-naver-7", member.reload.uid
  end

  test "마이페이지: 연결 안 된 회원에게 네이버 연결 버튼(POST 폼)을, 연결된 회원에게 연결됨 표시를 보인다" do
    member = email_member("synthetic-member@example.com")
    sign_in member

    get "/mypage"
    assert_select "form[action='/users/auth/naver'][method=post][data-turbo=false]", 1 do |forms|
      assert_select forms.first, "button[type=submit]", text: /네이버 계정 연결/
    end

    member.update!(provider: "naver", uid: "synthetic-naver-8")
    get "/mypage"
    assert_select "form[action='/users/auth/naver']", 0
    assert_match "네이버 계정 연결됨", response.body
  end
end
