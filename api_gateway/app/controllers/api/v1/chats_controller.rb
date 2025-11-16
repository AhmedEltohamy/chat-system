class Api::V1::ChatsController < Api::V1::BaseController

  CHAT_PATH = '/api/v1/chats'
  
  # GET /api/v1/applications/:token/chats
  def index
    forward_request(service_urls[:chat], CHAT_PATH, :get)
  end

  # POST /api/v1/applications/:token/chats
  def create
    forward_request(service_urls[:chat], CHAT_PATH, :post)
  end
  
end