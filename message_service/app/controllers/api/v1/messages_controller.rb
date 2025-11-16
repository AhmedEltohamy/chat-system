class Api::V1::MessagesController < ApplicationController
  before_action :validate_application_and_chat, only: [:create, :index]
  
  def create
    message_number = MessageSequenceService.instance.next_message_number(
      @application_id,
      @chat_id 
    )
    
    SharedMessageQueue.instance.publish(
      'message',
      'message.created',
      {
        chat_id: @chat_id,
        message_number: message_number,
        body: message_params[:body],
        created_at: Time.current.iso8601
      }
    )
    
    render json: {
      message_number: message_number,
      chat_number: @chat_number,
      created_at: Time.current.iso8601
    }, status: :created
  end
    
  def index
    page = params[:page]&.to_i || 1
    per_page = params[:per_page]&.to_i || 10

    if params[:search_term].present?
      search_results = Message.search_in_chat(@chat_id, params[:search_term])
      messages = Kaminari.paginate_array(search_results.records.to_a)
                         .page(page)
                         .per(per_page)
    else
      messages = Message.where(chat_id: @chat_id)
                        .ordered
                        .page(page)
                        .per(per_page)
    end

     render json: {
      messages: messages.map do |message|
        {
          message_number: message.message_number,
          body: message.body,
        }
      end,
      meta: {
        current_page: messages.current_page,
        total_pages: messages.total_pages,
        total_count: messages.total_count,
        per_page: per_page
      }
    }
  end
  
  private
  
  def validate_application_and_chat
    application_token = request.headers['X-Application-Token']
    chat_number = request.headers['X-Chat-Number'] || params[:chat_number]
    
    unless application_token && chat_number
      render json: { error: 'Application token and chat number required' }, status: :bad_request
      return false
    end
    
    application_client = ServiceClient.new(ENV.fetch('APPLICATION_SERVICE_URL'))
    app_data = application_client.get("/api/v1/applications/#{application_token}")
    
    unless app_data
      render json: { error: 'Application not found' }, status: :not_found
      return false
    end
    
    @application_id = app_data['id']
    @application_token = application_token
    
    chat_client = ServiceClient.new(ENV.fetch('CHAT_SERVICE_URL'))
    chat_data = chat_client.get("/api/v1/chats/#{chat_number}", {}, {
      'X-Application-Token' => application_token
    })
    
    unless chat_data
      render json: { error: 'Chat not found' }, status: :not_found
      return false
    end
    
    @chat_id = chat_data['id']
    @chat_number = chat_data['chat_number']
  end
  
  def message_params
    params.require(:message).permit(:body)
  end
end