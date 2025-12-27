class AssetsController < ApplicationController
  before_action :require_login
  before_action :ensure_view_permission
  before_action :set_asset, only: [:show, :edit, :update, :destroy]

  def index
    scope = Asset.order(:name)
    @query = params[:q].to_s.strip
    if @query.present?
      q = "%#{@query}%"
      scope = scope.where('name LIKE ? OR tag LIKE ? OR owner LIKE ? OR location LIKE ?', q, q, q, q)
    end
    count = scope.count
    @asset_pages = Paginator.new count, per_page_option, params[:page]
    @assets = scope.offset(@asset_pages.offset).limit(@asset_pages.per_page)
  end

  def show
    @ip_addresses = @asset.ip_addresses.order(:address)
  end

  def new
    authorize_manage!
    @asset = Asset.new(status: 'in_use')
  end

  def create
    authorize_manage!
    @asset = Asset.new(asset_params)
    if @asset.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to inventory_asset_path(@asset)
    else
      render :new
    end
  end

  def edit
    authorize_manage!
  end

  def update
    authorize_manage!
    if @asset.update(asset_params)
      flash[:notice] = l(:notice_successful_update)
      redirect_to inventory_asset_path(@asset)
    else
      render :edit
    end
  end

  def destroy
    authorize_manage!
    @asset.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to inventory_assets_path
  end

  def import
    authorize_manage!
    if request.get?
      return
    end
    file = params[:file]
    unless file && file.respond_to?(:path)
      flash[:error] = l(:error_no_file_selected)
      render :import and return
    end
    require 'csv'
    created = 0
    updated = 0
    failures = []
    CSV.foreach(file.path, headers: true) do |row|
      attrs = {
        name: row['Name'] || row['name'],
        tag: row['Tag'] || row['tag'],
        category: row['Category'] || row['category'],
        serial_number: row['Serial number'] || row['serial_number'] || row['Serial'],
        owner_email: row['Email'] || row['Owner email'] || row['owner_email'],
        location: row['Location'] || row['location'],
        owner: row['Owner'] || row['owner'],
        status: (row['Status'] || row['status'] || 'in_use'),
        purchased_on: parse_date(row['Purchased on'] || row['purchased_on']),
        notes: row['Description'] || row['Notes'] || row['notes']
      }.compact
      begin
        if attrs[:tag].present? && (existing = Asset.find_by(tag: attrs[:tag]))
          existing.assign_attributes(attrs)
          if existing.save
            updated += 1
          else
            failures << { row: row.to_h, errors: existing.errors.full_messages }
          end
        else
          asset = Asset.new(attrs)
          if asset.save
            created += 1
            ip = row['IP'] || row['Ip'] || row['ip']
            if ip.present?
              rec = asset.ip_addresses.find_or_initialize_by(address: ip)
              rec.assigned = true
              rec.status ||= 'unknown'
              rec.ip_pool ||= IpPool.find_for(ip)
              rec.save(validate: false)
            end
          else
            failures << { row: row.to_h, errors: asset.errors.full_messages }
          end
        end
      rescue => e
        failures << { row: row.to_h, errors: [e.message] }
      end
    end
    @import_result = { created: created, updated: updated, failed: failures.size, failures: failures }
    render :import_result
  end

  private

  def set_asset
    @asset = Asset.find(params[:id])
  end

  def asset_params
    params.require(:asset).permit(:name, :tag, :category, :serial_number, :owner_email, :location, :owner, :status, :purchased_on, :notes)
  end

  def authorize_manage!
    deny_access unless User.current.allowed_to?(:manage_inventory, nil, global: true)
  end

  def ensure_view_permission
    deny_access unless User.current.allowed_to?(:view_inventory, nil, global: true)
  end

  def parse_date(v)
    return nil if v.blank?
    Date.parse(v) rescue nil
  end
end

