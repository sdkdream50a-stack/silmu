source "https://rubygems.org"

gem "csv"
gem "json", ">= 2.19.2"  # CVE-2026-33210: DoS/정보노출 취약점 수정 버전

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.2"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Bundle and transpile JavaScript [https://github.com/rails/jsbundling-rails]
gem "jsbundling-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Bundle and process CSS [https://github.com/rails/cssbundling-rails]
gem "cssbundling-rails"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 2.0", ">= 2.0.3"
# image_processing 2.0 부터 ruby-vips 는 직접 적어야 한다(Active Storage 기본 변환기 :vips, Dockerfile 의 libvips).
# 1.x 때처럼 이미지 변환 시에만 불러온다 — 부팅 때 불러오면 libvips 없는 환경에서 앱이 켜지지 않는다.
gem "ruby-vips", require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  # 위험한 마이그레이션(remove_column, NOT NULL 추가 등)을 배포 전 감지
  gem "strong_migrations"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
  gem "letter_opener"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
end

# ========== silmu 추가 ==========
gem "rack-attack"
gem "devise", "~> 5.0"
gem "omniauth-kakao"
gem "omniauth-naver"
gem "omniauth-rails_csrf_protection"
gem "pagy", "~> 43.0"
gem "meta-tags", "~> 2.24"
gem "dotenv-rails", groups: [ :development, :test ]
gem "heroicon", "~> 1.0"

# ========== AI 기능 ==========
gem "anthropic"  # Claude API (AI 어시스턴트, 모더레이션)

# ========== 챗봇 기능 ==========
gem "pg_search"  # PostgreSQL 전문검색

# ========== PDF 처리 ==========
gem "combine_pdf"  # PDF 합치기/분할
gem "prawn"        # PDF 생성 및 페이지 번호
gem "pdf-reader"   # PDF 읽기/분석
gem "rubyzip"      # ZIP 파일 생성

# ========== SEO 모니터링 ==========
gem "whenever", require: false  # Cron job 관리

# ========== Google Analytics ==========
gem "google-analytics-data"  # GA4 Data API v1

# ========== 에러 모니터링 ==========
gem "sentry-ruby"
gem "sentry-rails"
gem "stackprof" # Sentry 프로파일러 (profiles_sample_rate=0.1 활성화에 필요)

# ========== 구조화 로깅 ==========
gem "lograge"   # 1-line JSON logs (응답시간·DB시간·뷰시간 집계용)
