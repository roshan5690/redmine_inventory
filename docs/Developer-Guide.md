# Redmine Asset & IP Inventory — Developer Guide

## Architecture Overview
A Rails engine-style Redmine plugin. Follows MVC with supporting service, job, and mailer layers. Two global permissions control access: `view_inventory` and `manage_inventory`.

- Entry: [init.rb](../init.rb)
- Routes: [config/routes.rb](../config/routes.rb)
- Settings UI: [app/views/settings/_inventory_settings.html.erb](../app/views/settings/_inventory_settings.html.erb)

## Models
- Asset ([app/models/asset.rb](../app/models/asset.rb))
  - Table: `inventory_assets`
  - Associations: `has_many :ip_addresses`
  - Validations: `name` required; `tag` required+unique; `status` required
  - Fields: `name, tag, category, serial_number, owner_email, location, owner, status, purchased_on, notes`

- IpAddress ([app/models/ip_address.rb](../app/models/ip_address.rb))
  - Table: `inventory_ip_addresses`
  - Associations: `belongs_to :asset`, `belongs_to :ip_pool`
  - Fields: `address, hostname, interface, mac_address, vendor, status, last_seen_at, asset_id, ip_pool_id`
  - Behaviors: auto-assign `ip_pool` before validation; scopes for range and status

- IpPool ([app/models/ip_pool.rb](../app/models/ip_pool.rb))
  - Table: `inventory_ip_pools`
  - Fields: `name, range_start, range_end, notes`
  - Methods:
    - `find_for(address)` → pool containing address (`INET_ATON` range check)
    - `ensure_free_pool` → create/configure Free pool from `Subnet (CIDR)`
    - `cidr_to_range(cidr)` → derive start/end from CIDR (/24 supported)

- AssetVerification ([app/models/asset_verification.rb](../app/models/asset_verification.rb))
  - Table: `inventory_asset_verifications`
  - Fields: `asset_id, owner_email, token, status, verified_at, verifier_name, comments, due_date`
  - Validations: status ∈ {pending, verified, declined, expired}; unique token
  - Callbacks: ensure token before validation

## Controllers
- AssetsController ([app/controllers/assets_controller.rb](../app/controllers/assets_controller.rb))
  - Filters: `require_login`, `ensure_view_permission`, `authorize_manage!`
  - Actions: index, show, new, create, edit, update, destroy
  - Import: `import` GET/POST; CSV headers support IP linking; result summary
  - Strong params: `asset_params`

- IpAddressesController ([app/controllers/ip_addresses_controller.rb](../app/controllers/ip_addresses_controller.rb))
  - Index supports filters: `pool_id`, `unassigned=1`, `status=up|down|unknown`
  - Scan: `scan` enqueues `IpScanJob` or service direct
  - Bulk assign: `bulk_assign_pool` assigns selected IDs to chosen pool or Free pool
  - Duplicate handling in `create`: updates existing by address

- IpPoolsController ([app/controllers/ip_pools_controller.rb](../app/controllers/ip_pools_controller.rb))
  - CRUD for pools; show page lists IPs in range with edit links

- AssetVerificationsController ([app/controllers/asset_verifications_controller.rb](../app/controllers/asset_verifications_controller.rb))
  - Public token endpoints: `show`, `confirm`, `decline` (skip `check_if_login_required`)
  - Admin: `index` list; `start` enqueues cycle job

- ExportsController ([app/controllers/exports_controller.rb](../app/controllers/exports_controller.rb))
  - `verifications_csv` builds enriched CSV (asset + IP details + verification status)

## Services
- IpScanner ([app/services/ip_scanner.rb](../app/services/ip_scanner.rb))
  - `scan!(subnet:, prefer_nmap:, nmap_flags:)` → entry point
  - `scan_with_nmap(subnet, flags)` → parses `-oG` greppable output, collects MAC/vendor/host
  - `scan_with_ping(subnet)` → `/24` sweep, marks up/down
  - `persist_results(up_ips, macs, hostnames, vendors)` → create/update IpAddress records; set `status`, `last_seen_at`, `vendor`, `ip_pool`
  - `fill_missing_macs_from_os_neighbor_table` → backfill MAC via `ip neigh` / `arp -an`
  - `detect_os_for(ip_list)` → per-host nmap `-O` XML parse; store `os_name` and accuracy
  - `resolve_vendor_from_oui(mac)` → OUI CSV lookup (`Setting.plugin_redmine_inventory['oui_file_path']`)
  - `fill_missing_down_records(subnet, observed)` → create `down` entries for unseen `/24`

## Jobs
- AssetVerificationJob ([app/jobs/asset_verification_job.rb](../app/jobs/asset_verification_job.rb))
  - For each asset with `owner_email`, creates pending `AssetVerification` unless recently verified; emails owner

## Mailers
- InventoryMailer ([app/mailers/inventory_mailer.rb](../app/mailers/inventory_mailer.rb))
  - `verification_request(verification)` → sends HTML & text templates with token link
  - Views: [app/views/inventory_mailer/verification_request.html.erb](../app/views/inventory_mailer/verification_request.html.erb), [.text.erb](../app/views/inventory_mailer/verification_request.text.erb)

## Views
Key screens:
- Assets: index/show/new/edit; import & import_result
- IP addresses: index (filters, bulk assign), new/edit
- IP pools: index/new/edit/show
- Asset verification: index (start cycle), token show (confirm/decline)
- Settings partial for plugin configuration

## Routes
See [config/routes.rb](../config/routes.rb)
- `resources :inventory_assets` with `collection import`
- `resources :ip_addresses` + `scan`, `bulk_assign_pool`
- `resources :ip_pools`
- Verification: `index`, `start`, token `show/confirm/decline`
- Export: `asset_verifications/export` (CSV)

## Permissions
- `view_inventory`: required to read lists
- `manage_inventory`: required to write (create/edit/delete/import/scan/start cycle/bulk assign)

## Settings
Stored under `Setting.plugin_redmine_inventory` keys:
- `subnet_cidr`, `scanner`, `nmap_flags`, `os_detection_enabled`, `oui_file_path`
- `free_pool_name`, `fill_missing_down`
- `verification_months`, `verification_subject`

## Database Schema
Main tables and notable indexes:
- `inventory_assets`: unique index on `tag`; index on `name`, `status`
- `inventory_ip_addresses`: index on `address`; foreign keys `asset_id`, `ip_pool_id`
- `inventory_ip_pools`
- `inventory_asset_verifications`: unique index on `token`; index on `status`

## Flows
- Scan → parse → persist → enrich → pool assign
- Verification start → create requests → send email → owner confirm/decline → export
- Import CSV → update by Tag or create new → optional IP linking

## Internationalization (i18n)
English strings in [config/locales/en.yml](../config/locales/en.yml). Add other locales as needed.

## Extensibility
- Add subnets: extend settings and scanner to iterate list of CIDRs
- Add per-project scoping: introduce project_id on assets/IPs and filter by project permissions
- Add attachments: link documents to verifications or assets via Redmine attachments API

