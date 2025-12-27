class AddOsFieldsToIpAddresses < ActiveRecord::Migration[5.2]
  def change
    unless column_exists?(:inventory_ip_addresses, :os_name)
      add_column :inventory_ip_addresses, :os_name, :string
    end
    unless column_exists?(:inventory_ip_addresses, :os_accuracy)
      add_column :inventory_ip_addresses, :os_accuracy, :integer
    end
    add_index :inventory_ip_addresses, :os_name unless index_exists?(:inventory_ip_addresses, :os_name)
  end
end

