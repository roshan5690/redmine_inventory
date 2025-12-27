class MakeAssetOptionalOnIpAddresses < ActiveRecord::Migration[5.2]
  def change
    change_column_null :inventory_ip_addresses, :asset_id, true
  end
end

