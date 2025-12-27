RedmineApp::Application.routes.draw do
  resources :inventory_assets, controller: 'assets' do
    collection do
      get  'import'
      post 'import'
    end
    resources :ip_addresses, only: [:index, :new, :create, :edit, :update, :destroy]
  end

  resources :ip_addresses, only: [:index, :new, :create, :edit, :update, :destroy]
  post 'ip_addresses/scan', to: 'ip_addresses#scan', as: :scan_ip_addresses
  post 'ip_addresses/bulk_assign_pool', to: 'ip_addresses#bulk_assign_pool', as: :bulk_assign_ip_pool
  resources :ip_pools
  get  'asset_verifications', to: 'asset_verifications#index', as: :asset_verifications
  post 'asset_verifications/start', to: 'asset_verifications#start', as: :start_asset_verifications
  get  'asset_verifications/export', to: 'exports#verifications_csv', as: :export_asset_verifications_csv, defaults: { format: :csv }
  get  'asset_verifications/:token', to: 'asset_verifications#show', as: :asset_verification
  post 'asset_verifications/:token/confirm', to: 'asset_verifications#confirm', as: :confirm_asset_verification
  post 'asset_verifications/:token/decline', to: 'asset_verifications#decline', as: :decline_asset_verification
end

