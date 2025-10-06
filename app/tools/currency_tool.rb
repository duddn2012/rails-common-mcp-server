require "mcp"
require "net/http"
require "json"
require "uri"

class CurrencyTool < MCP::Tool
  description "Get current exchange rate from one currency to another using Frankfurter API"

  input_schema(
    properties: {
      from: {
        type: "string",
        description: "Source currency code (e.g., USD, EUR, GBP)",
        default: "USD"
      },
      to: {
        type: "string",
        description: "Target currency code (e.g., KRW, JPY, EUR)",
        default: "KRW"
      }
    },
    required: [ "from", "to" ]
  )

  class << self
    def call(from:, to:, server_context:)
      # API 호출
      uri = URI("https://api.frankfurter.app/latest?from=#{from}&to=#{to}")
      response = Net::HTTP.get_response(uri)

      if response.is_a?(Net::HTTPSuccess)
        data = JSON.parse(response.body)
        rate = data.dig("rates", to)

        if rate
          result_text = "Exchange Rate: 1 #{from} = #{rate} #{to}\nDate: #{data['date']}"
        else
          result_text = "Error: Could not find exchange rate for #{from} to #{to}"
        end
      else
        result_text = "Error: API request failed with status #{response.code}"
      end

      MCP::Tool::Response.new([ {
        type: "text",
        text: result_text
      } ])
    rescue StandardError => e
      MCP::Tool::Response.new([ {
        type: "text",
        text: "Error: #{e.message}"
      } ])
    end
  end
end
