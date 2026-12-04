# frozen_string_literal: true

# Contabilidade base do Snap.Erp: plano de contas, centros de custo, contas bancarias
# e lancamentos em partidas dobradas. Todas as tabelas sao isoladas por empresa (account_id).
class CreateFinanceAccounting < ActiveRecord::Migration[7.0]
  def change
    create_table :finance_chart_accounts do |t|
      t.bigint :account_id, null: false
      t.bigint :parent_id
      t.string :code, null: false
      t.string :name, null: false
      t.string :kind, null: false # asset, liability, equity, revenue, expense
      t.boolean :analytic, null: false, default: true
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :finance_chart_accounts, %i[account_id code], unique: true
    add_index :finance_chart_accounts, :parent_id

    create_table :finance_cost_centers do |t|
      t.bigint :account_id, null: false
      t.string :code, null: false
      t.string :name, null: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :finance_cost_centers, %i[account_id code], unique: true

    create_table :finance_bank_accounts do |t|
      t.bigint :account_id, null: false
      t.bigint :chart_account_id, null: false
      t.string :name, null: false
      t.string :bank_code
      t.string :bank_name
      t.string :agency
      t.string :account_number
      t.decimal :opening_balance, precision: 14, scale: 2, null: false, default: 0
      t.date :opening_date
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :finance_bank_accounts, :account_id
    add_index :finance_bank_accounts, :chart_account_id

    create_table :finance_journal_entries do |t|
      t.bigint :account_id, null: false
      t.integer :number, null: false
      t.date :date, null: false
      t.string :lot, null: false, default: '000001' # lote contabil (como no SIGACTB)
      t.string :description, null: false
      t.string :status, null: false, default: 'posted' # posted, reversed
      t.string :source_type
      t.bigint :source_id
      t.bigint :reversal_of_id
      t.bigint :user_id
      t.timestamps
    end
    add_index :finance_journal_entries, %i[account_id number], unique: true
    add_index :finance_journal_entries, %i[account_id date]
    add_index :finance_journal_entries, %i[source_type source_id]
    add_index :finance_journal_entries, :reversal_of_id

    create_table :finance_journal_lines do |t|
      t.bigint :journal_entry_id, null: false
      t.bigint :chart_account_id, null: false
      t.bigint :cost_center_id
      t.decimal :debit, precision: 14, scale: 2, null: false, default: 0
      t.decimal :credit, precision: 14, scale: 2, null: false, default: 0
      t.string :memo
      t.timestamps
    end
    add_index :finance_journal_lines, :journal_entry_id
    add_index :finance_journal_lines, :chart_account_id
    add_index :finance_journal_lines, :cost_center_id

    # Calendario contabil: meses fechados nao aceitam lancamentos
    create_table :finance_accounting_periods do |t|
      t.bigint :account_id, null: false
      t.integer :year, null: false
      t.integer :month, null: false
      t.boolean :closed, null: false, default: false
      t.datetime :closed_at
      t.bigint :closed_by_id
      t.timestamps
    end
    add_index :finance_accounting_periods, %i[account_id year month], unique: true,
                                                     name: 'idx_finance_periods_account_year_month'

    add_foreign_key :finance_chart_accounts, :finance_chart_accounts, column: :parent_id
    add_foreign_key :finance_bank_accounts, :finance_chart_accounts, column: :chart_account_id
    add_foreign_key :finance_journal_lines, :finance_journal_entries, column: :journal_entry_id
    add_foreign_key :finance_journal_lines, :finance_chart_accounts, column: :chart_account_id
    add_foreign_key :finance_journal_lines, :finance_cost_centers, column: :cost_center_id
  end
end
