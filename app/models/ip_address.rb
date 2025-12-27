class IpAddress < ActiveRecord::Base
  self.table_name = 'inventory_ip_addresses'

  belongs_to :asset, optional: true
  belongs_to :ip_pool, class_name: 'IpPool', optional: true

  validates :address, presence: true

  STATUSES = %w[unknown up down].freeze
  validates :status, inclusion: { in: STATUSES }

  before_validation :assign_pool_by_address

  private

  def assign_pool_by_address
    return if address.blank?
    self.ip_pool ||= IpPool.find_for(address)
  end
end

