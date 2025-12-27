class AssetVerificationsController < ApplicationController
  skip_before_action :check_if_login_required, only: [:show, :confirm, :decline]
  before_action :require_login, except: [:show, :confirm, :decline]
  before_action :set_verification_by_token, only: [:show, :confirm, :decline]
  before_action :ensure_view_permission, except: [:show, :confirm, :decline]

  def index
    @verifications = AssetVerification.order(created_at: :desc).limit(100)
  end

  def start
    authorize_manage!
    AssetVerificationJob.perform_later
    flash[:notice] = l(:label_verification_started)
    redirect_to asset_verifications_path
  end

  def show
  end

  def confirm
    @verification.status = 'verified'
    @verification.verified_at = Time.now
    @verification.verifier_name = params[:name].presence
    @verification.comments = params[:comments].presence
    @verification.save(validate: false)
    render :show
  end

  def decline
    @verification.status = 'declined'
    @verification.comments = params[:comments].presence
    @verification.save(validate: false)
    render :show
  end

  private

  def set_verification_by_token
    @verification = AssetVerification.find_by(token: params[:token])
    raise ActiveRecord::RecordNotFound unless @verification
  end

  def ensure_view_permission
    deny_access unless User.current.allowed_to?(:view_inventory, nil, global: true)
  end

  def authorize_manage!
    deny_access unless User.current.allowed_to?(:manage_inventory, nil, global: true)
  end
end

