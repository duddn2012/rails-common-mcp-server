class CreateTools < ActiveRecord::Migration[8.0]
  def change
    create_table :tools do |t|
      t.string :name, null: false
      t.text :description
      t.json :input_schema
      t.json :output_schema
      t.text :handler_code, null: false
      t.boolean :enabled, default: true, null: false

      t.timestamps
    end

    add_index :tools, :name, unique: true
    add_index :tools, :enabled
  end
end
