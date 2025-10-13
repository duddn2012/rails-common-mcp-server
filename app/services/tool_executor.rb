class ToolExecutor
  class << self
    # Tool 설정에 따라 실행
    def execute(tool_record, args)
      case tool_record.tool_type
      when "api_call"
        execute_api_call(tool_record, args)
      when "echo"
        execute_echo(tool_record, args)
      else
        raise "Unknown tool type: #{tool_record.tool_type}"
      end
    end

    private

    # API 호출 실행
    def execute_api_call(tool_record, args)
      config = tool_record.config.deep_symbolize_keys

      # 템플릿 변수 치환
      url = interpolate(config[:url], args)
      params = interpolate_hash(config[:params] || {}, args)
      headers = interpolate_hash(config[:headers] || {}, args)
      body = interpolate_value(config[:body], args)

      # API 호출
      response = case config[:method]&.upcase
      when "GET"
        ApiClient.get(url, params: params, headers: headers)
      when "POST"
        ApiClient.post(url, body: body, headers: headers)
      when "PUT"
        ApiClient.put(url, body: body, headers: headers)
      when "DELETE"
        ApiClient.delete(url, headers: headers)
      else
        ApiClient.get(url, params: params, headers: headers)
      end

      # 응답 처리 (원본 args도 전달)
      process_response(response, config, args)
    end

    # Echo 실행 (템플릿 기반 안전한 문자열 반환)
    def execute_echo(tool_record, args)
      config = tool_record.config.deep_symbolize_keys
      template = config[:template]

      # 템플릿 변수 치환만 수행 (코드 실행 없음)
      interpolate(template, args)
    end

    # 템플릿 변수 치환 {{variable}}
    def interpolate(template, args)
      return template unless template.is_a?(String)

      result = template.dup
      args.each do |key, value|
        result.gsub!("{{#{key}}}", value.to_s)
      end
      result
    end

    def interpolate_hash(hash, args)
      hash.transform_values { |v| interpolate_value(v, args) }
    end

    def interpolate_value(value, args)
      case value
      when String
        interpolate(value, args)
      when Hash
        interpolate_hash(value, args)
      when Array
        value.map { |v| interpolate_value(v, args) }
      else
        value
      end
    end

    # 응답 처리
    def process_response(response, config, original_args = {})
      return "API Error: #{response[:status]}" unless response[:success]

      body = response[:body]

      # response_path가 있으면 특정 경로 추출
      extracted_data = if config[:response_path].present?
        extract_path(body, config[:response_path])
      else
        body
      end

      # response_template가 있으면 템플릿 적용
      if config[:response_template].present?
        # 원본 args + API 응답 데이터를 모두 사용 가능하게
        template_vars = original_args.merge(
          result: extracted_data,
          response: body
        )
        interpolate(config[:response_template], template_vars)
      else
        # JSON이면 문자열로 변환
        extracted_data.is_a?(Hash) || extracted_data.is_a?(Array) ? extracted_data.to_json : extracted_data.to_s
      end
    end

    # JSON path 추출 (예: "weather[0].description")
    def extract_path(data, path)
      path.split(".").reduce(data) do |obj, key|
        # 배열 인덱스 처리 (예: weather[0])
        if key =~ /(\w+)\[(\d+)\]/
          obj[$1.to_sym]&.dig($2.to_i) || obj[$1]&.dig($2.to_i)
        else
          obj.is_a?(Hash) ? (obj[key.to_sym] || obj[key]) : obj
        end
      end
    end
  end
end
