require 'redmine'

Redmine::Plugin.register :redmine_inventory do
  name 'Asset & IP Inventory'
  author 'Roshan Patil'
  description 'Manage hardware assets and IP address inventory within Redmine'
  version '0.1.0'
  url 'https://redmine.ufoengineering.local/redmine/redmine_inventory'
  author_url 'https://redmine.ufoengineering.local/redmine/'

  requires_redmine version_or_higher: '4.1.0'

  settings default: { 'inventory_menu_enabled' => '1' },
           partial: 'settings/inventory_settings'

  permission :view_inventory,
             { assets: [:index, :show], ip_addresses: [:index, :show] },
             read: true,
             global: true

  permission :manage_inventory,
             { assets: [:new, :create, :edit, :update, :destroy],
               ip_addresses: [:new, :create, :edit, :update, :destroy] },
             global: true

  menu :top_menu,
       :inventory,
       { controller: 'assets', action: 'index' },
       caption: :label_inventory,
       if: Proc.new { Setting.plugin_redmine_inventory['inventory_menu_enabled'].to_s == '1' && User.current.logged? && User.current.allowed_to?(:view_inventory, nil, global: true) }

  menu :top_menu,
       :ip_pools,
       { controller: 'ip_pools', action: 'index' },
       caption: :label_ip_pools,
       if: Proc.new { User.current.logged? && User.current.allowed_to?(:view_inventory, nil, global: true) }

  menu :top_menu,
       :asset_verifications,
       { controller: 'asset_verifications', action: 'index' },
       caption: :label_asset_verification,
       if: Proc.new { User.current.logged? && User.current.allowed_to?(:view_inventory, nil, global: true) }
end

