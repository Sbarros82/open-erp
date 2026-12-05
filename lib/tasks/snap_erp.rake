# frozen_string_literal: true

namespace :snap_erp do
  desc 'Ativa Educação para uma empresa específica: snap_erp:enable_education[account_id]'
  task :enable_education, [:account_id] => :environment do |_task, args|
    account = Account.find(Integer(args[:account_id].to_s, 10))
    feature = Feature.find_or_create_by!(feature_key: FeatureKey::EDUCATION) do |record|
      record.name = 'Educação'
      record.is_enabled = true
    end
    account.with_lock do
      account.account_features.find_or_initialize_by(feature: feature).update!(is_enabled: true)
    end
    puts "Educação ativada para a empresa ##{account.id}."
  end
end
