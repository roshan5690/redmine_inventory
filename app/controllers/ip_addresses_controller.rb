class IpAddressesController < ApplicationController
  before_action :require_login
  before_action :ensure_view_permission
  before_action :set_asset_from_nested, only: [:new, :create]
  before_action :set_ip_address, only: [:edit, :update, :destroy]

  def index
    scope = IpAddress.order(:address)
    if params[:pool_id].present?
      pool = IpPool.find_by(id: params[:pool_id])
      if pool
        scope = pool.ip_addresses_in_range.order(:address)
      end
    end
    if params[:unassigned].to_s == '1'
      scope = scope.where(asset_id: nil)
    end
    if params[:status].present? && %w[up down unknown].include?(params[:status])
      scope = scope.where(status: params[:status])
    end
    count = scope.count
    @ip_address_pages = Paginator.new count, per_page_option, params[:page]
    @ip_addresses = scope.offset(@ip_address_pages.offset).limit(@ip_address_pages.per_page)
  end

  def scan
    authorize_manage!
    IpScanJob.perform_later
    flash[:notice] = l(:label_scan_started)
    redirect_to ip_addresses_path
  end

  def bulk_assign_pool
    authorize_manage!
    ids = Array(params[:ids]).map(&:to_i).reject(&:zero?)
    pool = if params[:free].to_s == '1'
             IpPool.ensure_free_pool
           else
             IpPool.find_by(id: params[:pool_id])
           end
    if pool && ids.any?
      IpAddress.where(id: ids).update_all(ip_pool_id: pool.id)
      flash[:notice] = l(:notice_successful_update)
    else
      flash[:error] = l(:error_invalid_selection)
    end
    redirect_to ip_addresses_path(pool_id: params[:return_pool_id], unassigned: params[:return_unassigned])
  end

  def new
    authorize_manage!
    @ip_address = (@asset ? @asset.ip_addresses.build : IpAddress.new)
  end

  def create
    authorize_manage!
    attrs = ip_address_params
    existing = IpAddress.find_by(address: attrs[:address])
    if existing
      existing.assign_attributes(attrs)
      existing.asset_id = @asset.id if @asset && existing.asset_id.nil?
      if existing.save
        flash[:notice] = l(:notice_successful_update)
        redirect_to(@asset ? inventory_asset_path(@asset) : ip_addresses_path)
      else
        @ip_address = existing
        render :new
      end
    else
      @ip_address = (@asset ? @asset.ip_addresses.build(attrs) : IpAddress.new(attrs))
      if @ip_address.save
        flash[:notice] = l(:notice_successful_create)
        redirect_to(@asset ? inventory_asset_path(@asset) : ip_addresses_path)
      else
        render :new
      end
    end
  end

  def edit
    authorize_manage!
  end

  def update
    authorize_manage!
    if @ip_address.update(ip_address_params)
      flash[:notice] = l(:notice_successful_update)
      redirect_to inventory_asset_path(@ip_address.asset)
    else
      render :edit
    end
  end

  def destroy
    authorize_manage!
    asset = @ip_address.asset
    @ip_address.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to(asset ? inventory_asset_path(asset) : ip_addresses_path)
  end

  private

  def set_asset_from_nested
    @asset = Asset.find_by(id: params[:asset_id])
  end

  def set_ip_address
    @ip_address = IpAddress.find(params[:id])
  end

  def ip_address_params
    params.require(:ip_address).permit(:asset_id, :address, :hostname, :interface, :assigned, :notes)
  end

  def authorize_manage!
    deny_access unless User.current.allowed_to?(:manage_inventory, nil, global: true)
  end

  def ensure_view_permission
    deny_access unless User.current.allowed_to?(:view_inventory, nil, global: true)
  end
end

