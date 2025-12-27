class AddIpPoolIdToIpAddresses < ActiveRecord::Migration[5.2]
  def change
    unless column_exists?(:inventory_ip_addresses, :ip_pool_id)
      add_reference :inventory_ip_addresses, :ip_pool, index: true
      add_foreign_key :inventory_ip_addresses, :inventory_ip_pools, column: :ip_pool_id
    end
  end
end

