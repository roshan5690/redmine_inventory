# Redmine Inventory Plugin

Provides simple Asset and IP Address inventory management inside Redmine 4.1.x.

## Installation

1. Copy this folder to `REDMINE_ROOT/plugins/redmine_inventory`.
2. Run database migrations:
   - `bundle exec rake redmine:plugins:migrate RAILS_ENV=production NAME=redmine_inventory`
3. Restart Redmine.

The plugin adds a top menu entry "Inventory" for users with the `view_inventory` global permission. Managing records requires the `manage_inventory` global permission.

## Network scan / IP usage

Configure under Administration → Plugins → Asset & IP Inventory → Configure:
- `Subnet (CIDR)` e.g. `192.168.2.0/24`
- `Scanner`: `nmap` (preferred, if available on the server) or `ping`

Start a manual scan from Inventory → IP addresses → "Scan network".

Or schedule via cron:

```
*/10 * * * * cd /path/to/redmine && RAILS_ENV=production bundle exec rake redmine_inventory:scan
```

Results populate `status` (`up`/`down`) and `last_seen_at` on IP records. Unknown/discovered IPs will be created if not present.

### MAC & Vendor capture
Using `nmap -sn -PR` on the same L2 segment, MAC and vendor are captured when available and shown on the IP list and asset pages. If MAC is missing, the scanner falls back to the OS neighbor table (`ip neigh` / `arp -an`) to fill entries.

If your Redmine host is not on the same VLAN/L2 domain as targets, MAC/vendor may be unavailable due to routing. Running scans with appropriate privileges can also improve ARP discovery.

### OS detection (optional)
Enable "Enable OS detection" in plugin settings to run `nmap -O --osscan-guess` per live host and record the best match and accuracy. This is slower and may require elevated privileges. You can customize `nmap flags` for the discovery run.

### MAC OUI vendor mapping (optional)
Provide an OUI CSV at the path configured in settings (format: `XX:XX:XX,Vendor`). The scanner uses this file to fill vendor when nmap does not report it. IEEE OUI data can be exported and converted to CSV.

## Asset verification

Configure under Administration → Plugins → Asset & IP Inventory → Configure:
- Verification frequency (months)
- Verification email subject

Start a cycle via a scheduled job or manually:

```
RAILS_ENV=production bundle exec rails runner 'AssetVerificationJob.perform_now'
```

Owners receive an email with a tokenized link to confirm or decline. Results are visible at `/redmine/asset_verifications` and can be exported to CSV.

