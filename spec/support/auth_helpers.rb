module AuthHelpers
  def jwt_token_for(user)
    token, _payload = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    token
  end
end

RSpec.configure do |config|
  config.include AuthHelpers
end
