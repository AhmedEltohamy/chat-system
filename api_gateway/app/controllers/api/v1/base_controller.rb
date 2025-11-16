class Api::V1::BaseController < ApplicationController
  include HTTParty
  
  before_action :extract_token
  
  private
  
  def extract_token
    @token = params[:token]
  end
  
  def forward_request(service_url, endpoint, method = :get)
    headers = build_headers
    query_params = build_query_params
    
    full_url = "#{service_url}#{endpoint}"
    full_url += "?#{query_params}" if query_params.present?
    
    options = { headers: headers }
    
    case method.to_sym
    when :get
      response = HTTParty.get(full_url, options)
    when :post
      options[:body] = request.raw_post
      response = HTTParty.post(full_url, options)
    when :put
      options[:body] = request.raw_post
      response = HTTParty.put(full_url, options)
    when :patch
      options[:body] = request.raw_post
      response = HTTParty.patch(full_url, options)
    when :delete
      response = HTTParty.delete(full_url, options)
    end
    
    render json: response.parsed_response, status: response.code
  rescue HTTParty::Error, Net::OpenTimeout, Net::ReadTimeout => e
    Rails.logger.error "Service communication error: #{e.message}"
    render json: { error: 'Service unavailable' }, status: :service_unavailable
  rescue => e
    Rails.logger.error "Unexpected error: #{e.message}"
    render json: { error: 'Internal server error' }, status: :internal_server_error
  end
  
  def build_headers
    headers = {
      'Content-Type' => 'application/json',
      'Accept' => 'application/json'
    }
    
    # Forward original headers
    request.headers.each do |key, value|
      next unless key.start_with?('HTTP_')
      
      header_name = key.sub(/^HTTP_/, '').split('_').map(&:capitalize).join('-')
      headers[header_name] = value
    end
    
    # Add application token header if token exists
    headers['X-Application-Token'] = @token if @token.present?
    
    headers
  end
  
  def build_query_params
    query_params = request.query_parameters.except(:token, :chat_number)
    
    # Add chat_number as query param if present
    query_params[:chat_number] = params[:chat_number] if params[:chat_number].present?
    
    query_params.to_query if query_params.any?
  end
  
  def service_urls
    @service_urls ||= {
      application: ENV.fetch('APPLICATION_SERVICE_URL', 'http://application_service:3000'),
      chat: ENV.fetch('CHAT_SERVICE_URL', 'http://chat_service:3000'),
      message: ENV.fetch('MESSAGE_SERVICE_URL', 'http://message_service:3000')
    }
  end
end