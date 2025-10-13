class McpController < ActionController::API
  def sse
    # Initialize server and transport if not already done
    McpServerManager.initialize_server_with_transport
    transport = McpServerManager.transport

    # Use Rack interface
    rack_status, rack_headers, rack_body = transport.handle_request(request)

    # Set response
    self.status = rack_status
    rack_headers.each { |k, v| response.headers[k] = v }
    self.response_body = rack_body
  end

  # Keep the JSON endpoint for testing
  def handle
    McpServerManager.initialize_server
    server = McpServerManager.server
    render json: server.handle_json(request.body.read)
  end
end
