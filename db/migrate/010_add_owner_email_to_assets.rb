class AddOwnerEmailToAssets < ActiveRecord::Migration[5.2]
  def change
    unless column_exists?(:inventory_assets, :owner_email)
      add_column :inventory_assets, :owner_email, :string
      add_index :inventory_assets, :owner_email
    end
  end
end

