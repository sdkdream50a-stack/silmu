class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  def kakao
    handle_auth("카카오")
  end

  def naver
    handle_auth("네이버")
  end

  def failure
    redirect_to root_path, alert: "소셜 로그인에 실패했습니다. 다시 시도해주세요."
  end

  private

  def handle_auth(kind)
    auth = request.env["omniauth.auth"]
    return link_to_current_user(auth, kind) if user_signed_in?

    @user = User.from_omniauth(auth)
    if @user.persisted?
      sign_in_and_redirect @user, event: :authentication
      set_flash_message(:notice, :success, kind: kind) if is_navigational_format?
    elsif @user.errors.of_kind?(:email, :taken)
      # 같은 이메일로 이미 가입한 회원. 이메일만 보고 그 회원에 자동 연결하지 않는다 — 소셜 계정에 적힌 이메일의
      # 진짜 주인인지 여기선 알 수 없어서, 자동 연결하면 남의 계정으로 들어갈 길이 생긴다.
      # 비밀번호로 로그인한 본인이 마이페이지에서 직접 연결하게 한다 (test/integration/naver_login_callback_test.rb).
      redirect_to new_user_session_path,
                  alert: "이 #{kind} 계정의 이메일로 이미 가입한 회원이 있습니다. 이메일로 로그인한 뒤 " \
                         "마이페이지에서 «#{kind} 계정 연결»을 누르면 다음부터 #{kind}로 로그인할 수 있습니다."
    else
      session["devise.omniauth_data"] = auth.except("extra")
      redirect_to new_user_registration_url, alert: "#{kind} 계정 연동에 문제가 발생했습니다."
    end
  end

  # 로그인한 회원이 마이페이지의 연결 버튼으로 다녀온 경우. 시작 요청은 CSRF 토큰, 돌아온 요청은 state 로
  # 같은 사람의 요청임을 OmniAuth 가 이미 확인했다.
  def link_to_current_user(auth, kind)
    linked = User.find_by(provider: auth.provider, uid: auth.uid)
    if linked == current_user
      redirect_to mypage_path, notice: "이미 #{kind} 계정이 연결되어 있습니다."
    elsif linked
      redirect_to mypage_path, alert: "이 #{kind} 계정은 다른 회원과 연결되어 있어 연결할 수 없습니다."
    elsif current_user.provider.present?
      redirect_to mypage_path, alert: "이미 다른 소셜 계정이 연결되어 있어 연결할 수 없습니다."
    else
      current_user.update!(provider: auth.provider, uid: auth.uid)
      redirect_to mypage_path, notice: "#{kind} 계정을 연결했습니다. 다음부터 #{kind}로 로그인할 수 있습니다."
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to mypage_path, alert: "이 #{kind} 계정은 다른 회원과 연결되어 있어 연결할 수 없습니다."
  end
end
