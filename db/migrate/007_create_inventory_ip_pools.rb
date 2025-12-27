class CreateInventoryIpPools < ActiveRecord::Migration[5.2]
  def change
    create_table :inventory_ip_pools do |t|
      t.string :name, null: false
      t.string :range_start, null: false
      t.string :range_end, null: false
      t.text   :notes
      t.timestamps
    end
    add_index :inventory_ip_pools, :name, unique: true
  end
end

