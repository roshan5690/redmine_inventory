class IpPool < ActiveRecord::Base
  self.table_name = 'inventory_ip_pools'

  has_many :ip_addresses

  validates :name, presence: true, uniqueness: true
  validates :range_start, presence: true
  validates :range_end, presence: true
  validate :range_order

  def range_order
    return if range_start.blank? || range_end.blank?
    errors.add(:range_end, 'must be >= start') if ip_to_i(range_end) < ip_to_i(range_start)
  end

  def size
    (ip_to_i(range_end) - ip_to_i(range_start) + 1)
  end

  def include?(address)
    ai = ip_to_i(address)
    ai >= ip_to_i(range_start) && ai <= ip_to_i(range_end)
  end

  def ip_addresses_in_range
    IpAddress.where("INET_ATON(address) BETWEEN INET_ATON(?) AND INET_ATON(?)", range_start, range_end)
  end

  def counts
    rel = ip_addresses_in_range
    {
      discovered: rel.count,
      up: rel.where(status: 'up').count,
      assigned: rel.where.not(asset_id: nil).count
    }
  end

  def self.find_for(address)
    where("INET_ATON(?) BETWEEN INET_ATON(range_start) AND INET_ATON(range_end)", address).first
  end

  def self.ensure_free_pool
    name = Setting.plugin_redmine_inventory['free_pool_name'].presence || 'Free IPs'
    pool = IpPool.find_by(name: name)
    return pool if pool
    cidr = Setting.plugin_redmine_inventory['subnet_cidr'].presence || '192.168.2.0/24'
    start_ip, end_ip = cidr_to_range(cidr)
    IpPool.create!(name: name, range_start: start_ip, range_end: end_ip, notes: 'Automatically created free IP pool')
  end

  def self.cidr_to_range(cidr)
    addr, bits = cidr.split('/')
    bits = bits.to_i
    parts = addr.split('.').map(&:to_i)
    ip_i = parts.inject(0) { |a,o| (a<<8) + o }
    mask = ((1<<bits) - 1) << (32-bits)
    network = ip_i & mask
    broadcast = network | ((1<<(32-bits)) - 1)
    [int_to_ip(network + 1), int_to_ip(broadcast - 1)]
  rescue
    [addr, addr]
  end

  def self.int_to_ip(int)
    [24,16,8,0].map { |b| (int >> b) & 255 }.join('.')
  end

  private

  def ip_to_i(ip)
    ip.split('.').map(&:to_i).inject(0) { |acc, o| (acc << 8) + o }
  end
end

