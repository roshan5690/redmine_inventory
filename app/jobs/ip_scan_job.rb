class IpScanJob < ActiveJob::Base
  queue_as :default

  def perform
    subnet = Setting.plugin_redmine_inventory['subnet_cidr'].presence || '192.168.2.0/24'
    prefer_nmap = Setting.plugin_redmine_inventory['scanner'].to_s == 'nmap'
    flags = Setting.plugin_redmine_inventory['nmap_flags'].presence || '-sn -PR'
    IpScanner.scan!(subnet: subnet, prefer_nmap: prefer_nmap, nmap_flags: flags)
  end
end

