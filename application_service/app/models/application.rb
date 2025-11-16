class Application < ApplicationRecord
    validates :name, presence: true
    validates :token, presence: true, uniqueness: true
    
    before_validation :generate_token, on: :create
    
    private
    
    def generate_token
        self.token = SecureRandom.hex(16) if token.blank?
    end
end
