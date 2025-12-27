class AddVendorToIpAddresses < ActiveRecord::Migration[5.2]
  def change
    unless column_exists?(:inventory_ip_addresses, :vendor)
      add_column :inventory_ip_addresses, :vendor, :string
      add_index :inventory_ip_addresses, :vendor
    end
    unless index_exists?(:inventory_ip_addresses, :mac_address)
      add_index :inventory_ip_addresses, :mac_address
    end
  end
end

