class Asset < ActiveRecord::Base
  self.table_name = 'inventory_assets'

  has_many :ip_addresses, dependent: :destroy

  validates :name, presence: true
  validates :tag, presence: true, uniqueness: true
  validates :status, presence: true
end

