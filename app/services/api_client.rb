require "faraday"
require "json"

class ApiClient
  class << self
    # GET 요청
    def get(url, params: {}, headers: {})
      response = connection.get(url) do |req|
        req.params = params
        headers.each { |k, v| req.headers[k] = v }
      end

      parse_response(response)
    end

    # POST 요청
    def post(url, body: {}, headers: {})
      response = connection.post(url) do |req|
        req.headers["Content-Type"] = "application/json"
        headers.each { |k, v| req.headers[k] = v }
        req.body = body.is_a?(String) ? body : body.to_json
      end

      parse_response(response)
    end

    # PUT 요청
    def put(url, body: {}, headers: {})
      response = connection.put(url) do |req|
        req.headers["Content-Type"] = "application/json"
        headers.each { |k, v| req.headers[k] = v }
        req.body = body.is_a?(String) ? body : body.to_json
      end

      parse_response(response)
    end

    # DELETE 요청
    def delete(url, headers: {})
      response = connection.delete(url) do |req|
        headers.each { |k, v| req.headers[k] = v }
      end

      parse_response(response)
    end

    private

    def connection
      @connection ||= Faraday.new do |f|
        f.request :url_encoded
        f.adapter Faraday.default_adapter
        f.options.timeout = 30
        f.options.open_timeout = 10
      end
    end

    def parse_response(response)
      {
        status: response.status,
        headers: response.headers.to_h,
        body: parse_body(response.body),
        success: response.success?
      }
    end

    def parse_body(body)
      JSON.parse(body)
    rescue JSON::ParserError
      body
    end
  end
end
