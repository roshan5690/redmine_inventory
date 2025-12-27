require 'open3'

class IpScanner
  def self.command_available?(cmd)
    system("which #{cmd} > /dev/null 2>&1")
  end

  def self.scan!(subnet:, prefer_nmap: true, nmap_flags: '-sn -PR')
    if prefer_nmap && command_available?('nmap')
      scan_with_nmap(subnet, nmap_flags)
    else
      scan_with_ping(subnet)
    end
  end

  def self.scan_with_nmap(subnet, flags)
    safe_flags = flags.to_s.gsub(/[^\w\s\-]/, '').strip
    safe_flags = '-sn -PR' if safe_flags.empty?
    out, _err, status = Open3.capture3("nmap #{safe_flags} #{subnet} -oG -")
    return false unless status.success?
    up_ips = {}
    macs = {}
    vendors = {}
    hostnames = {}
    out.each_line do |line|
      next unless line.start_with?('Host:')
      ip = line[/Host:\s+([\d\.]+)/, 1]
      host = line[/\(([^\)]*)\)/, 1]
      up = line.include?('Status: Up')
      mac = line[/MAC Address:\s+([0-9A-Fa-f:\-]+)/, 1]
      vendor = line[/MAC Address:[^\(]*\(([^\)]*)\)/, 1]
      up_ips[ip] = up
      macs[ip] = mac if mac
      vendors[ip] = vendor if vendor
      hostnames[ip] = host if host && !host.empty?
    end
    persist_results(up_ips, macs, hostnames, vendors)
    fill_missing_macs_from_os_neighbor_table
    if Setting.plugin_redmine_inventory['fill_missing_down'].to_s == '1'
      fill_missing_down_records(subnet, up_ips)
    end

    # Optional OS detection using nmap -O per host
    if Setting.plugin_redmine_inventory['os_detection_enabled'].to_s == '1'
      detect_os_for(up_ips.select { |_, up| up }.keys)
    end
  end

  def self.scan_with_ping(subnet)
    base, mask = subnet.split('/')
    octets = base.split('.').map(&:to_i)
    # only supports /24 for simplicity
    return false unless mask.to_i == 24
    1.upto(254) do |last|
      ip = [octets[0], octets[1], octets[2], last].join('.')
      _out, _err, status = Open3.capture3("ping -c 1 -W 1 #{ip}")
      persist_results({ ip => status.success? }, {}, {})
    end
  end

  def self.persist_results(up_ips, macs, hostnames, vendors = {})
    now = Time.now
    up_ips.each do |ip, is_up|
      rec = IpAddress.find_or_initialize_by(address: ip)
      rec.assigned = false if rec.assigned.nil?
      rec.status = is_up ? 'up' : 'down'
      rec.last_seen_at = now if is_up
      rec.mac_address = macs[ip] if macs[ip]
      rec.vendor = vendors[ip] if vendors[ip]
      # If vendor missing, try local OUI lookup
      if rec.vendor.blank? && rec.mac_address.present?
        v = resolve_vendor_from_oui(rec.mac_address)
        rec.vendor = v if v
      end
      rec.hostname = hostnames[ip] if hostnames[ip]
      # Assign pool
      rec.ip_pool ||= IpPool.find_for(ip)
      rec.save(validate: false)
    end
    true
  end

  def self.fill_missing_macs_from_os_neighbor_table
    # Linux neighbor table
    out, _err, status = Open3.capture3('ip neigh')
    if status.success?
      out.each_line do |line|
        ip = line[/^(\d+\.\d+\.\d+\.\d+)/, 1]
        mac = line[/lladdr\s+([0-9A-Fa-f:\-]+)/, 1]
        next unless ip && mac
        rec = IpAddress.find_by(address: ip)
        next unless rec && rec.mac_address.blank?
        rec.update_columns(mac_address: mac)
      end
    else
      # Fallback to arp
      out, _err, status = Open3.capture3('arp -an')
      if status.success?
        out.each_line do |line|
          ip = line[/\((\d+\.\d+\.\d+\.\d+)\)/, 1]
          mac = line[/(([0-9a-f]{2}:){5}[0-9a-f]{2})/i, 1]
          next unless ip && mac
          rec = IpAddress.find_by(address: ip)
          next unless rec && rec.mac_address.blank?
          rec.update_columns(mac_address: mac)
        end
      end
    end
  end

  def self.detect_os_for(ip_list)
    ip_list.each do |ip|
      # Use nmap OS detection; prefer XML for robust parsing
      out, _err, status = Open3.capture3("nmap -O --osscan-guess -oX - #{ip}")
      next unless status.success?
      begin
        require 'rexml/document'
        doc = REXML::Document.new(out)
        osmatch = doc.elements['//osmatch']
        next unless osmatch
        name = osmatch.attributes['name']
        acc = osmatch.attributes['accuracy']
        rec = IpAddress.find_by(address: ip)
        next unless rec
        rec.update_columns(os_name: name, os_accuracy: (acc.to_i if acc))
      rescue StandardError
        # ignore parse errors
      end
    end
  end

  def self.resolve_vendor_from_oui(mac)
    prefix = mac.to_s[0,8].downcase
    prefix = prefix.gsub('-', ':')
    # Normalize to XX:XX:XX
    parts = prefix.split(':')[0,3]
    return nil unless parts.size == 3
    key = parts.join(':')
    # External OUI file support
    path = Setting.plugin_redmine_inventory['oui_file_path']
    if path && File.file?(path)
      begin
        File.foreach(path) do |line|
          next if line.strip.empty?
          # CSV: OUI,Vendor
          if line =~ /^(\h\h:\h\h:\h\h),(.*)$/
            k = $1.downcase
            vendor = $2.strip
            return vendor if k == key
          end
        end
      rescue StandardError
        # ignore file errors
      end
    end
    # Minimal built-in mappings
    builtin = {
      '52:54:00' => 'QEMU/Red Hat',
      '00:1e:67' => 'Cisco',
      '00:0a:f7' => 'Hewlett Packard',
      '84:b8:02' => 'Dell',
      'a4:bf:01' => 'Apple'
    }
    builtin[key]
  end

  def self.fill_missing_down_records(subnet, observed)
    base, mask = subnet.split('/')
    return unless mask.to_i == 24
    octets = base.split('.').map(&:to_i)
    missing = {}
    1.upto(254) do |last|
      ip = [octets[0], octets[1], octets[2], last].join('.')
      next if observed.key?(ip)
      missing[ip] = false
    end
    persist_results(missing, {}, {})
  end
end

