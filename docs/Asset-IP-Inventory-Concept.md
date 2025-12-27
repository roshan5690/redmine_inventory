# Redmine Asset & IP Inventory — Concept Document

## Overview
A Redmine plugin that centralizes hardware assets and local network IP usage. It discovers devices, categorizes IP ranges into pools, links IPs to assets, and runs periodic owner verification with audit-friendly exports.

## Objectives
- Maintain a single-source inventory of assets and their network presence
- Provide pools for structured IP planning and quick free/down identification
- Automate discovery using nmap or ping and enrich records (MAC, vendor, OS)
- Verify ownership every N months via email and capture confirmations/declines
- Export comprehensive audit datasets to CSV for Excel review

## Scope
- Assets: laptops, workstations, servers, network equipment
- IP addresses: discovered hosts within a configured subnet (supports /24 fully)
- Pools: named ranges for organizational grouping and planning
- Verification: email-based confirmation for asset owners
- Reports: CSV exports with asset and IP details

## Key Features
- Asset management: create/edit, CSV import, unique `tag`, owner and location metadata
- IP discovery: `nmap -sn -PR` preferred or `/24` ping sweep; sets `status` and `last_seen`
- Enrichment: MAC/vendor via nmap and neighbor tables; optional OS fingerprint
- IP Pools: define ranges (e.g., Server, Workstation); auto-assign IPs to pools
- Free/down filtering: list IPs that are not reachable and unassigned to any asset
- Bulk actions: assign multiple IPs to pools, including a configurable Free pool
- Verification cycle: generate tokenized requests to owners and collect responses
- CSV export: full asset and IP details for audits

## Architecture
- Models
  - `Asset` (`inventory_assets`): name, tag, category, serial_number, owner_email, location, owner, status, purchased_on, notes
  - `IpAddress` (`inventory_ip_addresses`): address, hostname, interface, mac_address, vendor, status, last_seen_at, asset_id, ip_pool_id
  - `IpPool` (`inventory_ip_pools`): name, range_start, range_end, notes; methods for range matching
  - `AssetVerification` (`inventory_asset_verifications`): asset_id, owner_email, token, status, verified_at, verifier_name, comments, due_date
- Controllers: `AssetsController`, `IpAddressesController`, `IpPoolsController`, `AssetVerificationsController`, `ExportsController`
- Background job: `AssetVerificationJob` creates requests and sends emails
- Mailer: `InventoryMailer` with HTML/text templates
- Scanner service: `IpScanner` parses nmap output, persists results, enriches data
- Routes: inventory resources, verification token endpoints, CSV export
- Permissions: `view_inventory` and `manage_inventory` (global)
- Settings: subnet CIDR, scanner type, OS detection, OUI file, free pool name, fill missing down, verification frequency and subject

## Data Model Highlights
- Unique indexes: asset `tag`, verification `token`, useful secondary indexes for lookups
- Range queries use MySQL `INET_ATON` to compare IPs within pool bounds
- Discovery creates/updates `IpAddress` records; assets link to IPs via `asset_id`

## Operational Workflows
- Discovery: run manual scan or scheduled rake; records are updated with status and last_seen
- Pooling: create pools, auto-assignment kicks in during persistence and shows pool usage
- Free/down view: filter IP list by `status=down` and `asset_id=NULL` to identify truly free addresses
- Verification cycle: start via UI or job; owners respond without login using token links
- Reporting: export comprehensive CSV for audits

## Security & Compliance
- Token-based verification links; login skipped only for `show/confirm/decline` token routes
- No secrets logged; settings handle email and scanner flags
- Permissions gate inventory views and management actions

## Dependencies
- Optional `nmap` for robust L2 discovery and OS detection
- System neighbor table access (`ip neigh`/`arp -an`) for MAC backfill

## Risks & Mitigations
- Incomplete MAC/vendor off routed networks: mitigated via neighbor table and OUI file
- OS detection accuracy varies: stored with reported accuracy; feature optional
- Email deliverability: depends on SMTP config; provide UI/job retries

## Roadmap Ideas
- Multiple subnets support and scan scheduling UI
- Role-based owner self-service view inside Redmine
- Attachments for verification documents

