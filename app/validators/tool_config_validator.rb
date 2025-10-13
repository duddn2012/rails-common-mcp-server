class ToolConfigValidator < ActiveModel::Validator
  ALLOWED_TYPES = %w[api_call echo].freeze
  ALLOWED_METHODS = %w[GET POST PUT PATCH DELETE].freeze

  def validate(record)
    return if record.config.blank?

    case record.tool_type
    when "api_call"
      validate_api_call_config(record)
    when "echo"
      validate_echo_config(record)
    else
      record.errors.add(:tool_type, "must be one of: #{ALLOWED_TYPES.join(', ')}")
    end
  end

  private

  def validate_api_call_config(record)
    config = record.config.deep_symbolize_keys

    # method 검증
    unless ALLOWED_METHODS.include?(config[:method]&.upcase)
      record.errors.add(:config, "method must be one of: #{ALLOWED_METHODS.join(', ')}")
    end

    # url 검증
    if config[:url].blank?
      record.errors.add(:config, "url is required")
    elsif !valid_url?(config[:url])
      record.errors.add(:config, "url must be a valid URL or template")
    end

    # headers 검증 (선택)
    if config[:headers].present? && !config[:headers].is_a?(Hash)
      record.errors.add(:config, "headers must be a hash")
    end

    # params 검증 (선택)
    if config[:params].present? && !config[:params].is_a?(Hash)
      record.errors.add(:config, "params must be a hash")
    end

    # body 검증 (선택)
    if config[:body].present? && ![ Hash, String ].any? { |klass| config[:body].is_a?(klass) }
      record.errors.add(:config, "body must be a hash or string")
    end
  end

  def validate_echo_config(record)
    config = record.config.deep_symbolize_keys

    if config[:template].blank?
      record.errors.add(:config, "template is required for echo type")
    end
  end

  def valid_url?(url)
    # URL 또는 템플릿 형식 {{variable}} 허용
    url =~ URI::DEFAULT_PARSER.make_regexp || url.include?("{{")
  end
end
