# frozen_string_literal: true

GoodJob.preserve_job_records = true

# Tarefas agendadas do Snap.Erp (ligadas com ENABLE_CRON=1).
Rails.application.configure do
  config.good_job.cron = (config.good_job.cron || {}).merge(
    purchasing_reorder_check: {
      cron: '0 7 * * *',
      class: 'Purchasing::ReorderCheckJob',
      description: 'Cria cotação em rascunho para produtos abaixo do estoque mínimo'
    }
  )
end
