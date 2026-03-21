require "devise/orm/active_record"

# Custom Warden failure app — returns JSON 401 instead of an HTML redirect.
# Devise's default FailureApp tries to redirect and write to the session,
# which crashes in Rails API mode (no session store).
class JsonUnauthorizedResponse
  def self.call(_env)
    [
      401,
      { "Content-Type" => "application/json" },
      [ { error: "You need to sign in or sign up before continuing" }.to_json ]
    ]
  end
end

Devise.setup do |config|
  config.mailer_sender = "please-change-me-at-config-initializers-devise@example.com"
  config.case_insensitive_keys = [ :email ]
  config.strip_whitespace_keys = [ :email ]
  config.skip_session_storage = [ :http_auth, :token_auth ]
  # API-only: prevent Devise's FailureApp from trying to write to the session
  # (which doesn't exist in API mode) when authentication fails.
  config.navigational_formats = []
  config.stretches = Rails.env.test? ? 1 : 12
  config.reconfirmable = false
  config.expire_all_remember_me_on_sign_out = true
  config.password_length = 8..128
  config.email_regexp = /\A[^@\s]+@[^@\s]+\z/
  config.reset_password_within = 6.hours
  config.sign_out_via = :delete

  # Point Warden's failure app at our JSON responder so unauthenticated
  # requests receive { "error": "..." } with status 401 instead of a
  # session-write crash or an HTML redirect.
  config.warden do |manager|
    manager.failure_app = JsonUnauthorizedResponse
  end

  # JWT configuration
  config.jwt do |jwt|
    jwt.secret = Rails.application.credentials.secret_key_base
    jwt.dispatch_requests = [
      [ "POST", %r{^/api/v1/auth/sign_in$} ]
    ]
    jwt.revocation_requests = [
      [ "DELETE", %r{^/api/v1/auth/sign_out$} ]
    ]
    jwt.expiration_time = 1.day.to_i
  end
end
