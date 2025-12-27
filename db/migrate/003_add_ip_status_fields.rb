class AddIpStatusFields < ActiveRecord::Migration[5.2]
  def change
    unless column_exists?(:inventory_ip_addresses, :status)
      add_column :inventory_ip_addresses, :status, :string, null: false, default: 'unknown'
      add_index :inventory_ip_addresses, :status
    end
    unless column_exists?(:inventory_ip_addresses, :last_seen_at)
      add_column :inventory_ip_addresses, :last_seen_at, :datetime
    end
    unless column_exists?(:inventory_ip_addresses, :mac_address)
      add_column :inventory_ip_addresses, :mac_address, :string
    end
  end
end

