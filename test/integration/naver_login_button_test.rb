# frozen_string_literal: true

require "test_helper"

# 네이버 로그인 버튼은 POST 폼이어야 한다.
# OmniAuth 2 + omniauth-rails_csrf_protection 은 인증 시작을 POST(+CSRF 토큰)로만 받는다.
# 2026-03-28 부터 버튼이 GET 링크(link_to)였고, 운영에서 누르면 «페이지를 찾을 수 없습니다»(404)였다
# (2026-12-08 운영 확인: GET 404, 같은 주소 POST 는 네이버 인증 주소로 302).
class NaverLoginButtonTest < ActionDispatch::IntegrationTest
  AUTH_PATH = "/users/auth/naver"

  # 시험 환경은 CSRF 보호를 끄므로 토큰 칸이 안 그려진다. 운영과 같게 켜고 본다.
  setup do
    @forgery_protection_was = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery_protection_was
  end

  [
    [ "/users/sign_in", "네이버로 로그인" ],
    [ "/users/sign_up", "네이버로 시작하기" ]
  ].each do |page, label|
    test "#{page} 의 네이버 버튼은 CSRF 토큰을 실은 POST 폼이다" do
      get page
      assert_response :success

      assert_select "form[action='#{AUTH_PATH}']", 1 do |forms|
        form = forms.first
        assert_equal "post", form["method"], "네이버 인증 시작은 POST 여야 한다"
        assert_equal "false", form["data-turbo"], "외부 인증 주소로 넘어가므로 Turbo 가 가로채면 안 된다"
        assert_select form, "input[type=hidden][name=authenticity_token]", 1
        assert_select form, "input[name=_method]", 0
        assert_select form, "button[type=submit]", text: /#{label}/
      end
    end

    test "#{page} 에 네이버 인증 주소로 가는 GET 링크가 없다" do
      get page
      assert_select "a[href^='#{AUTH_PATH}']", 0
    end
  end

  test "OmniAuth 인증 시작은 GET 을 받지 않는다 (버튼이 POST 여야 하는 이유)" do
    assert_not_includes OmniAuth.config.allowed_request_methods.map(&:to_s), "get"
  end
end
