class CreateAssetVerifications < ActiveRecord::Migration[5.2]
  def change
    create_table :inventory_asset_verifications do |t|
      t.references :asset, null: false, foreign_key: { to_table: :inventory_assets }
      t.string  :owner_email, null: false
      t.string  :token, null: false
      t.string  :status, null: false, default: 'pending'
      t.datetime :verified_at
      t.string  :verifier_name
      t.text    :comments
      t.date    :due_date
      t.timestamps
    end
    add_index :inventory_asset_verifications, :token, unique: true
    add_index :inventory_asset_verifications, :status
  end
end

