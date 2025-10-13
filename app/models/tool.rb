class Tool < ApplicationRecord
  ALLOWED_TYPES = %w[api_call echo].freeze

  validates :name, presence: true, uniqueness: true
  validates :description, presence: true
  validates :input_schema, presence: true
  validates :tool_type, presence: true, inclusion: { in: ALLOWED_TYPES }
  validates :config, presence: true

  validates_with ToolConfigValidator

  scope :enabled, -> { where(enabled: true) }
  scope :by_type, ->(type) { where(tool_type: type) }

  # Validate input_schema is valid JSON schema
  validate :validate_input_schema_structure

  private

  def validate_input_schema_structure
    return if input_schema.blank?

    unless input_schema.is_a?(Hash) && input_schema.key?("properties")
      errors.add(:input_schema, "must have 'properties' key")
    end
  end
end
