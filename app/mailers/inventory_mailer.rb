class InventoryMailer < ActionMailer::Base
  def verification_request(verification)
    @verification = verification
    subject = Setting.plugin_redmine_inventory['verification_subject'].presence || 'Asset verification request'
    from = Setting.mail_from
    mail to: verification.owner_email, from: from, subject: subject
  end
end

