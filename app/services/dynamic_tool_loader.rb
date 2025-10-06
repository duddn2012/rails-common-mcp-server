class DynamicToolLoader
  class << self
    # DB의 Tool 레코드로부터 MCP::Tool 클래스를 동적으로 생성
    def build_tool_class(tool_record)
      tool_name = tool_record.name
      tool_description = tool_record.description
      tool_input_schema = tool_record.input_schema.deep_symbolize_keys
      tool_output_schema = tool_record.output_schema&.deep_symbolize_keys || {}
      handler_code = tool_record.handler_code

      tool_class = Class.new(MCP::Tool) do
        description tool_description
        input_schema(tool_input_schema)

        # MCP SDK가 tool name을 가져올 때 사용하는 메서드들 오버라이드
        define_singleton_method(:name) do
          tool_name
        end

        define_singleton_method(:to_s) do
          tool_name
        end

        # handler_code를 실행하는 call 메서드 정의
        define_singleton_method(:call) do |server_context:, **args|
          # handler_code 내에서 args를 사용할 수 있도록 바인딩
          context = Object.new

          # args의 각 키를 인스턴스 변수로 설정
          args.each do |key, value|
            context.instance_variable_set("@#{key}", value)
            context.define_singleton_method(key) { instance_variable_get("@#{key}") }
          end

          # server_context도 접근 가능하도록
          context.instance_variable_set(:@server_context, server_context)
          context.define_singleton_method(:server_context) { @server_context }

          # output_schema도 접근 가능하도록
          context.instance_variable_set(:@output_schema, tool_output_schema)
          context.define_singleton_method(:output_schema) { @output_schema }

          # handler_code 실행
          result = context.instance_eval(handler_code)

          # 결과 처리 - DynamicToolLoader의 클래스 메서드 호출
          DynamicToolLoader.format_response(result, tool_output_schema, tool_name)
        rescue StandardError => e
          MCP::Tool::Response.new([ {
            type: "text",
            text: "Error in #{tool_name}: #{e.message}\n#{e.backtrace.first(5).join("\n")}"
          } ])
        end

        # Tool 이름 반환 (MCP SDK가 요구하는 메서드)
        define_singleton_method(:tool_name) do
          tool_name
        end
      end

      # 동적으로 상수에 할당하여 클래스 이름 부여
      const_name = tool_name.camelize
      begin
        Object.const_set(const_name, tool_class) unless Object.const_defined?(const_name)
      rescue NameError
        # 이미 정의된 경우 무시
      end

      tool_class
    end

    # 응답 포맷팅
    # MCP 응답 형식: { content: [ { type: "text", text: "..." }, ... ] }
    def format_response(result, output_schema, tool_name)
      # 이미 MCP::Tool::Response면 그대로 반환
      return result if result.is_a?(MCP::Tool::Response)

      # handler_code에서 이미 content 배열을 반환한 경우
      if result.is_a?(Array) && result.all? { |item| item.is_a?(Hash) && item[:type] }
        return MCP::Tool::Response.new(result)
      end

      # output_schema에 따라 content 배열 생성
      content = if output_schema.present? && output_schema[:type].present?
        case output_schema[:type]
        when "text"
          [ { type: "text", text: result.to_s } ]
        when "json"
          # JSON으로 응답 (text type으로 감싸서)
          [ { type: "text", text: result.is_a?(String) ? result : result.to_json } ]
        when "image"
          # 이미지 응답 (result는 { data: "base64...", mimeType: "image/png" } 형태)
          if result.is_a?(Hash) && result[:data] && result[:mimeType]
            [ { type: "image", data: result[:data], mimeType: result[:mimeType] } ]
          else
            [ { type: "text", text: "Invalid image response format" } ]
          end
        when "resource"
          # 리소스 응답
          if result.is_a?(Hash) && result[:uri]
            [ { type: "resource", resource: result } ]
          else
            [ { type: "text", text: "Invalid resource response format" } ]
          end
        when "multiple"
          # 여러 개의 content 항목 (result는 배열이어야 함)
          if result.is_a?(Array)
            result.map { |item| item.is_a?(Hash) ? item : { type: "text", text: item.to_s } }
          else
            [ { type: "text", text: result.to_s } ]
          end
        else
          # 기본: text
          [ { type: "text", text: result.to_s } ]
        end
      else
        # output_schema가 없으면 기본 text 응답
        [ { type: "text", text: result.to_s } ]
      end

      MCP::Tool::Response.new(content)
    end

    # DB에서 활성화된 모든 tool을 로드
    def load_all_tools
      Tool.enabled.map { |tool_record| build_tool_class(tool_record) }
    end

    # 특정 tool만 로드
    def load_tool(tool_name)
      tool_record = Tool.enabled.find_by(name: tool_name)
      return nil unless tool_record

      build_tool_class(tool_record)
    end
  end
end
