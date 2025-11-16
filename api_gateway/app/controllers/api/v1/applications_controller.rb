class Api::V1::ApplicationsController < Api::V1::BaseController
  
  APPLICATION_PATH = '/api/v1/applications'
  
  # GET /api/v1/applications
  def index
    forward_request(service_urls[:application], APPLICATION_PATH, :get)
  end
  
  # GET /api/v1/applications/:token
  def show
    forward_request(service_urls[:application], "#{APPLICATION_PATH}/#{@token}", :get)
  end

  # POST /api/v1/applications
  def create
    forward_request(service_urls[:application], APPLICATION_PATH, :post)
  end
  
  # PATCH /api/v1/applications/:token
  def update
    forward_request(service_urls[:application], "#{APPLICATION_PATH}/#{@token}", :patch)
  end
  
end