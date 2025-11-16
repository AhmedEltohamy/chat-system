require 'net/http'
require 'json'

class ServiceClient
  def initialize(base_url)
    @base_url = base_url
  end
  
  def get(path, params = {}, headers = {})
    uri = URI("#{@base_url}#{path}")
    uri.query = URI.encode_www_form(params) if params.any?
    
    http = Net::HTTP.new(uri.host, uri.port)
    request = Net::HTTP::Get.new(uri)
    
    # Add custom headers
    headers.each { |key, value| request[key] = value }
    
    response = http.request(request)
    parse_response(response)
  end
  
  def post(path, data = {}, headers = {})
    uri = URI("#{@base_url}#{path}")
    
    http = Net::HTTP.new(uri.host, uri.port)
    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    
    # Add custom headers
    headers.each { |key, value| request[key] = value }
    
    request.body = data.to_json
    
    response = http.request(request)
    parse_response(response)
  end
  
  def patch(path, data = {}, headers = {})
    uri = URI("#{@base_url}#{path}")
    
    http = Net::HTTP.new(uri.host, uri.port)
    request = Net::HTTP::Patch.new(uri)
    request['Content-Type'] = 'application/json'
    
    # Add custom headers
    headers.each { |key, value| request[key] = value }
    
    request.body = data.to_json
    
    response = http.request(request)
    parse_response(response)
  end
  
  private
  
  def parse_response(response)
    case response.code.to_i
    when 200..299
      JSON.parse(response.body)
    when 404
      nil
    else
      raise "Service error: #{response.code} - #{response.body}"
    end
  end
end