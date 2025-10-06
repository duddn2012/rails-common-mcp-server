class McpController < ActionController::API
  def handle
    # Initialize server if not already done
    McpServerManager.initialize_server

    # Get transport from manager
    transport = McpServerManager.transport

    # Handle the request
    status, headers, body = transport.handle_request(request)

    # Set response headers
    headers.each do |key, value|
      response.set_header(key, value)
    end

    # Render the response
    render body: body.join, status: status
  end
end
