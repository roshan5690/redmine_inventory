require 'csv'

class ExportsController < ApplicationController
  before_action :require_login
  before_action :ensure_view_permission

  def verifications_csv
    scope = AssetVerification.order(created_at: :desc)
    csv = CSV.generate do |out|
      out << [
        'Asset',
        'Tag',
        'Category',
        'Serial number',
        'Location',
        'Owner',
        'Owner email',
        'Asset status',
        'IP addresses',
        'MAC addresses',
        'Hostnames',
        'Vendors',
        'IP statuses',
        'IP last seen',
        'Verification status',
        'Verified at',
        'Comments'
      ]
      scope.includes(:asset).each do |v|
        a = v.asset
        ips = a.ip_addresses.order(:address)
        addresses = ips.map(&:address).compact.join(' | ')
        macs      = ips.map(&:mac_address).compact.join(' | ')
        hosts     = ips.map(&:hostname).compact.join(' | ')
        vendors   = ips.map(&:vendor).compact.join(' | ')
        statuses  = ips.map { |i| i.status }.compact.join(' | ')
        seen      = ips.map { |i| i.last_seen_at }.compact.join(' | ')
        out << [
          a.name,
          a.tag,
          a.category,
          a.serial_number,
          a.location,
          a.owner,
          v.owner_email,
          a.status,
          addresses,
          macs,
          hosts,
          vendors,
          statuses,
          seen,
          v.status,
          v.verified_at,
          v.comments
        ]
      end
    end
    send_data csv, filename: "asset_verifications_#{Date.today}.csv"
  end

  private

  def ensure_view_permission
    deny_access unless User.current.allowed_to?(:view_inventory, nil, global: true)
  end
end

