class Tool < ApplicationRecord
  validates :name, presence: true, uniqueness: true
  validates :description, presence: true
  validates :handler_code, presence: true
  validates :input_schema, presence: true

  scope :enabled, -> { where(enabled: true) }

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
