require "mcp"
require "mcp/server/transports/streamable_http_transport"

class McpServerManager
  class << self
    attr_reader :server, :transport

    def initialize_server
      @server ||= MCP::Server.new(
        name: "rails_mcp_server",
        tools: load_all_tools
      )
      @transport ||= MCP::Server::Transports::StreamableHTTPTransport.new(@server)
    end

    def load_all_tools
      # 정적 tool (CurrencyTool 등)
      static_tools = [ CurrencyTool ]

      # 동적 tool (DB에서 로드)
      dynamic_tools = DynamicToolLoader.load_all_tools

      static_tools + dynamic_tools
    end

    def reload_tools
      return if @server.nil?

      # 서버의 tools 배열을 새로 로드된 tool들로 교체
      new_tools = load_all_tools
      @server.instance_variable_set(:@tools, new_tools)

      Rails.logger.info "MCP tools reloaded: #{new_tools.map(&:tool_name).join(', ')}"
    end

    def add_tool(tool_class)
      return if @server.nil?

      tools = @server.instance_variable_get(:@tools)
      tools << tool_class unless tools.include?(tool_class)
    end

    def remove_tool(tool_class)
      return if @server.nil?

      tools = @server.instance_variable_get(:@tools)
      tools.delete(tool_class)
    end

    def reset_server
      @server = nil
      @transport = nil
      initialize_server
    end
  end
end
