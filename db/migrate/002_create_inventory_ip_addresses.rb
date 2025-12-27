class CreateInventoryIpAddresses < ActiveRecord::Migration[5.2]
  def change
    create_table :inventory_ip_addresses do |t|
      t.references :asset, null: false, foreign_key: { to_table: :inventory_assets }
      t.string  :address, null: false
      t.string  :hostname
      t.string  :interface
      t.boolean :assigned, null: false, default: true
      t.string  :status, null: false, default: 'unknown'
      t.datetime :last_seen_at
      t.string  :mac_address
      t.text    :notes

      t.timestamps
    end

    add_index :inventory_ip_addresses, :address, unique: true
    add_index :inventory_ip_addresses, :hostname
    add_index :inventory_ip_addresses, :status
  end
end

