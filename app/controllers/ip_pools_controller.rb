class IpPoolsController < ApplicationController
  before_action :require_login
  before_action :ensure_view_permission
  before_action :set_pool, only: [:show, :edit, :update, :destroy]

  def index
    @pools = IpPool.order(:name)
  end

  def show
    @counts = @pool.counts
    @ip_addresses = @pool.ip_addresses_in_range.order(:address)
  end

  def new
    authorize_manage!
    @pool = IpPool.new
  end

  def create
    authorize_manage!
    @pool = IpPool.new(pool_params)
    if @pool.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to ip_pools_path
    else
      render :new
    end
  end

  def edit
    authorize_manage!
  end

  def update
    authorize_manage!
    if @pool.update(pool_params)
      flash[:notice] = l(:notice_successful_update)
      redirect_to ip_pools_path
    else
      render :edit
    end
  end

  def destroy
    authorize_manage!
    @pool.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to ip_pools_path
  end

  private

  def set_pool
    @pool = IpPool.find(params[:id])
  end

  def pool_params
    params.require(:ip_pool).permit(:name, :range_start, :range_end, :notes)
  end

  def authorize_manage!
    deny_access unless User.current.allowed_to?(:manage_inventory, nil, global: true)
  end

  def ensure_view_permission
    deny_access unless User.current.allowed_to?(:view_inventory, nil, global: true)
  end
end

