class CreateInventoryAssets < ActiveRecord::Migration[5.2]
  def change
    create_table :inventory_assets do |t|
      t.string  :name, null: false
      t.string  :tag, null: false
      t.string  :category
      t.string  :serial_number
      t.string  :owner_email
      t.string  :location
      t.string  :owner
      t.string  :status, null: false, default: 'in_use'
      t.date    :purchased_on
      t.text    :notes

      t.timestamps
    end

    add_index :inventory_assets, :tag, unique: true
    add_index :inventory_assets, :name
    add_index :inventory_assets, :status
  end
end

