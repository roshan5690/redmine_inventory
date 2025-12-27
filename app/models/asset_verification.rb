class AssetVerification < ActiveRecord::Base
  self.table_name = 'inventory_asset_verifications'

  belongs_to :asset

  STATUSES = %w[pending verified declined expired].freeze
  validates :status, inclusion: { in: STATUSES }
  validates :owner_email, presence: true
  validates :token, presence: true, uniqueness: true

  before_validation :ensure_token

  def ensure_token
    self.token ||= SecureRandom.hex(16)
  end
end

