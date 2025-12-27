class AssetVerificationJob < ActiveJob::Base
  queue_as :default

  def perform
    months = Setting.plugin_redmine_inventory['verification_months'].to_i
    months = 6 if months <= 0
    due = Date.today + months.months
    Asset.order(:id).find_each do |asset|
      email = asset.try(:owner_email).presence
      next unless email
      last = AssetVerification.where(asset_id: asset.id).order(verified_at: :desc).first
      next if last && last.verified_at && last.verified_at > months.months.ago
      v = AssetVerification.create!(asset: asset, owner_email: email, due_date: due)
      InventoryMailer.verification_request(v).deliver_later
    end
  end
end

