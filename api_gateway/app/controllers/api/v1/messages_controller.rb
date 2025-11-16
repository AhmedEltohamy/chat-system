class Api::V1::MessagesController < Api::V1::BaseController
  
  MESSAGE_PATH = '/api/v1/messages'
  
  # GET /api/v1/applications/:token/chats/:chat_number/messages
  def index
    forward_request(service_urls[:message], MESSAGE_PATH, :get)
  end

  # POST /api/v1/applications/:token/chats/:chat_number/messages
  def create
    forward_request(service_urls[:message], MESSAGE_PATH, :post)
  end
end