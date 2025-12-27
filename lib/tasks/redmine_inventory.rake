# frozen_string_literal: true

namespace :redmine_inventory do
  desc 'Scan subnet and update IP statuses'
  task scan: :environment do
    IpScanJob.perform_now
    puts 'Inventory scan completed.'
  end
end

