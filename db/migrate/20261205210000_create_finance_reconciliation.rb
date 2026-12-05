# frozen_string_literal: true

# Conciliação bancária: extratos OFX importados, suas linhas e regras automáticas (tarifas, IOF...).
class CreateFinanceReconciliation < ActiveRecord::Migration[7.2]
  def change
    create_table :finance_bank_statements do |t|
      t.references :account, null: false, foreign_key: true
      t.references :bank_account, null: false, foreign_key: { to_table: :finance_bank_accounts }
      t.references :imported_by, null: false, foreign_key: { to_table: :users }
      t.string :file_name, null: false
      t.date :starts_on
      t.date :ends_on
      t.bigint :ledger_balance_cents
      t.integer :lines_count, null: false, default: 0
      t.integer :skipped_count, null: false, default: 0
      t.timestamps
    end

    create_table :finance_reconciliation_rules do |t|
      t.references :account, null: false, foreign_key: true
      t.string :pattern, null: false
      t.string :direction, null: false, default: 'debit'
      t.references :chart_account, null: false, foreign_key: { to_table: :finance_chart_accounts }
      t.references :cost_center, foreign_key: { to_table: :finance_cost_centers }
      t.timestamps
      t.check_constraint "direction IN ('debit', 'credit', 'any')", name: 'finance_reconciliation_rules_direction'
    end

    create_table :finance_statement_lines do |t|
      t.references :account, null: false, foreign_key: true
      t.references :bank_statement, null: false, foreign_key: { to_table: :finance_bank_statements }
      t.references :bank_account, null: false, foreign_key: { to_table: :finance_bank_accounts }
      t.string :fitid, null: false
      t.date :posted_on, null: false
      t.bigint :amount_cents, null: false
      t.string :name
      t.string :memo
      t.string :status, null: false, default: 'pending'
      t.references :cash_entry, foreign_key: { to_table: :finance_cash_entries }, index: { unique: true }
      t.references :journal_entry, foreign_key: { to_table: :finance_journal_entries }
      t.references :reconciliation_rule, foreign_key: { to_table: :finance_reconciliation_rules, on_delete: :nullify }
      t.references :reconciled_by, foreign_key: { to_table: :users }
      t.datetime :reconciled_at
      t.timestamps
      t.index %i[bank_account_id fitid], unique: true, name: 'idx_finance_statement_lines_fitid'
      t.index %i[account_id status posted_on], name: 'idx_finance_statement_lines_queue'
      t.check_constraint "status IN ('pending', 'matched', 'posted', 'ignored')", name: 'finance_statement_lines_status'
      t.check_constraint 'amount_cents <> 0', name: 'finance_statement_lines_nonzero'
    end
  end
end
