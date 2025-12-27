# Redmine Asset & IP Inventory — User Manual

## Installation
- Copy to `REDMINE_ROOT/plugins/redmine_inventory`
- Run migrations: `bundle exec rake redmine:plugins:migrate RAILS_ENV=production NAME=redmine_inventory`
- Restart Redmine

## Permissions
- Grant users `view_inventory` to see Inventory, IP Pools, Asset verification
- Grant `manage_inventory` to add/edit/delete, scan, import, bulk assign

## Configuration
- Administration → Plugins → Asset & IP Inventory → Configure
- Subnet (CIDR): e.g. `192.168.2.0/24`
- Scanner: `nmap` (preferred) or `ping`
- Nmap flags: default `-sn -PR`
- Enable OS detection (optional)
- OUI file path (optional) `XX:XX:XX,Vendor` CSV
- Free pool name
- Fill missing down entries
- Verification frequency (months) and email subject

## Assets
- Inventory → Assets → New
- Fields: Name, Tag (unique), Category, Serial number, Email, Location, Owner, Status, Purchased on, Description
- Import multiple: Inventory → Assets → Import Assets; CSV headers:
  `Name, Tag, Category, Serial number, Email, Location, Owner, Status, Purchased on, Description, IP`
  - Existing rows update by Tag
  - Optional IP links and marks assigned

## IP Pools
- Inventory → IP Pools → New
- Define named ranges: e.g., Server `192.168.2.1–20`, Workstation `192.168.2.110–150`
- Show pool details and IPs; edit IPs inline via Actions

## IP Addresses
- Inventory → IP addresses
- Actions: New, Scan network, Show unassigned, Show down, Show free (down)
- Bulk assign selected to a pool or the Free pool
- Router or device IPs: edit the row and link to the correct asset

## Network Scan
- Inventory → IP addresses → Scan network
- nmap mode captures MAC/vendor; OS detection optional per live host
- ping mode sweeps `/24`; marks up/down
- Fill missing down creates records for unseen `/24` addresses

## Asset Verification
- Start cycle: Asset verification → Start verification cycle
- Owners receive email with token link; no login required
- Confirm or Decline on the page; comments optional
- Review results on Asset verification page
- Export CSV: includes assets, serial, IPs, network details, and verification status

## Export
- Asset verification → Export CSV
- Columns: Asset, Tag, Category, Serial number, Location, Owner, Owner email, Asset status, IP addresses, MAC addresses, Hostnames, Vendors, IP statuses, IP last seen, Verification status, Verified at, Comments

## Troubleshooting
- Asset save fails: ensure unique Tag and required fields
- IP bulk assign errors: apply migration adding `ip_pool_id` and restart
- Verification page empty: add `owner_email`, start cycle, check mail config
- Links redirect or 404: set host name correctly; ensure routes loaded; restart
- nmap not found: switch to ping scan or install nmap on the server

## Tips
- Use meaningful Tags (WS-###, SRV-###) for import/update matching
- Keep pools aligned to operational ranges; leverage filters for free/down visibility
- Schedule verification job via cron or CI to maintain audit cadence

