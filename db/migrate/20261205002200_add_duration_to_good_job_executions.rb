# frozen_string_literal: true

class AddDurationToGoodJobExecutions < ActiveRecord::Migration[7.2]
  def up
    add_column :good_job_executions, :duration, :interval, if_not_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Esta coluna pode existir antes da migração e contém dados de execução.'
  end
end
