# frozen_string_literal: true

namespace :snap_erp do
  {
    enable_education: ['EDUCATION', 'Educação'],
    enable_clinic: ['CLINIC', 'Clínica']
  }.each do |task_name, (feature_name, label)|
    desc "Ativa #{label} para uma empresa específica: snap_erp:#{task_name}[account_id]"
    task task_name, [:account_id] => :environment do |_task, args|
      account = Account.find(Integer(args[:account_id].to_s, 10))
      feature_key = FeatureKey.const_get(feature_name)
      feature = Feature.find_or_create_by!(feature_key: feature_key) do |record|
        record.name = label
        record.is_enabled = true
      end
      abort "O módulo #{label} está desativado globalmente." unless feature.is_enabled?

      account.with_lock do
        account.account_features.find_or_initialize_by(feature: feature).update!(is_enabled: true)
      end
      puts "#{label} ativada para a empresa ##{account.id}."
    end
  end
end
