class ChangeToolsStructure < ActiveRecord::Migration[8.0]
  def change
    # handler_code 제거하고 구조화된 config로 변경
    remove_column :tools, :handler_code, :text

    # tool_type 추가 (api_call, webhook, custom 등)
    add_column :tools, :tool_type, :string, null: false, default: "api_call"

    # 구조화된 설정을 저장할 config 컬럼 추가
    add_column :tools, :config, :json, default: {}

    # 인덱스 추가
    add_index :tools, :tool_type
  end
end
