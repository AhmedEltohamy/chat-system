class Api::V1::ChatsController < ApplicationController
  before_action :validate_application, only: [:create, :show, :index]
  
  def create
    chat_number = ChatSequenceService.instance.next_chat_number(@application_id)
    
    SharedMessageQueue.instance.publish(
      'chat',
      'chat.created',
      {
        application_id: @application_id,
        chat_number: chat_number,
        created_at: Time.current.iso8601
      }
    )
    
    render json: {
      chat_number: chat_number,
      created_at: Time.current.iso8601
    }, status: :created
  end
  
  def show
    chat_number = params[:chat_number]
    cached_chat = get_cached_chat(@application_id, chat_number)
    
    if cached_chat
      render json: cached_chat
    else
      chat = Chat.find_by(application_id: @application_id, chat_number: chat_number)
      
      if chat
        cache_chat(chat)
        render json: 
        {
          id: chat.id,
          chat_number: chat.chat_number,
          messages_count: chat.messages_count,
          created_at: chat.created_at
        }
      else
        render json: { error: 'Chat not found' }, status: :not_found
      end
    end
  end
  
  def index
    page = params[:page]&.to_i || 1
    per_page = params[:per_page]&.to_i || 10
    
    chats = Chat.where(application_id: @application_id)
                .page(page)
                .per(per_page)
                .order(:chat_number)
    
    render json: {
      chats: chats.map do |chat|
        {
          chat_number: chat.chat_number,
          messages_count: chat.messages_count,
        }
      end,
      meta: {
        current_page: chats.current_page,
        total_pages: chats.total_pages,
        total_count: chats.total_count,
        per_page: per_page
      }
    }
  end
  
  private
  
  def validate_application
    token = request.headers['X-Application-Token'] || params[:application_token]
    
    unless token
      render json: { error: 'Application token required' }, status: :bad_request
      return false
    end
    
    application_client = ServiceClient.new(ENV.fetch('APPLICATION_SERVICE_URL'))
    app_data = application_client.get("/api/v1/applications/#{token}")
    
    if app_data
      @application_id = app_data['id']
      @application_token = token
    else
      render json: { error: 'Application not found' }, status: :not_found
      return false
    end
  end
  
  def cache_chat(chat)
    chat_data = chat.as_json(only: [:id, :chat_number, :messages_count, :application_id])
    SharedRedisClient.instance.setex("chat:#{chat.application_id}:#{chat.chat_number}", 15.minutes.to_i, chat_data.to_json)
  end
  
  def get_cached_chat(application_id, chat_number)
    cached_data = SharedRedisClient.instance.get("chat:#{application_id}:#{chat_number}")
    cached_data ? JSON.parse(cached_data) : nil
  end
end