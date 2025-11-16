class Api::V1::ApplicationsController < ApplicationController
  def create
    application = Application.new(application_params)
    
    if application.save
      cache_application(application)
      
      render json: {
        token: application.token,
        name: application.name,
        chats_count: application.chats_count
      }, status: :created
    else
      render json: { errors: application.errors }, status: :unprocessable_entity
    end
  end

  def index
    page = params[:page]&.to_i || 1
    per_page = params[:per_page]&.to_i || 10
    
    applications = Application.page(page).per(per_page).order(:id)
    
    render json: {
      applications: applications.map do |app|
        {
          token: app.token,
          name: app.name,
          chats_count: app.chats_count
        }
      end,
      meta: {
        current_page: applications.current_page,
        total_pages: applications.total_pages,
        total_count: applications.total_count,
        per_page: per_page
      }
    }
  end
  
  def show
    cached_app = get_cached_application(params[:token])
    
    if cached_app
      render json: cached_app
    else
      application = Application.find_by(token: params[:token])
      
      if application
        cache_application(application)
        render json: {
          id: application.id,
          token: application.token,
          name: application.name,
          chats_count: application.chats_count
        }
      else
        render json: { error: 'Application not found' }, status: :not_found
      end
    end
  end

  def update
    application = Application.find_by(token: params[:token])
    
    if application.nil?
      render json: { error: 'Application not found' }, status: :not_found
      return
    end
    
    if application.update(application_params)

      cache_application(application)
      
      render json: {
        token: application.token,
        name: application.name,
        chats_count: application.chats_count
      }, status: :ok
    else
      render json: { errors: application.errors }, status: :unprocessable_entity
    end
  end

  private
  
  def application_params
    params.require(:application).permit(:name)
  end
  
  def cache_application(application)
    app_data = application.as_json(only: [:id, :name, :token, :chats_count])
    SharedRedisClient.instance.setex("app:#{application.token}", 15.minutes.to_i, app_data.to_json)
  end
  
  def get_cached_application(token)
    cached_data = SharedRedisClient.instance.get("app:#{token}")
    cached_data ? JSON.parse(cached_data) : nil
  end
  
end