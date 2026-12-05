# frozen_string_literal: true

class AddFinancePayablesAndCashEntries < ActiveRecord::Migration[7.2]
  def up
    add_column :finance_receivables, :voided_at, :datetime
    add_check_constraint :finance_receivables, 'paid_at IS NULL OR voided_at IS NULL',
                         name: 'finance_receivables_payment_or_void'

    create_table :finance_payables do |t|
      t.references :account, null: false, foreign_key: true
      t.references :supplier, null: false, foreign_key: true
      t.string :source_key, null: false
      t.string :description, null: false
      t.integer :installment_number, null: false, default: 1
      t.bigint :amount_cents, null: false
      t.date :due_on, null: false
      t.datetime :paid_at
      t.references :paid_by, foreign_key: { to_table: :users }
      t.datetime :voided_at
      t.timestamps
      t.index %i[account_id source_key installment_number], unique: true, name: 'index_finance_payables_source'
      t.index %i[account_id due_on], name: 'index_finance_payables_due'
      t.check_constraint 'amount_cents > 0 AND installment_number > 0', name: 'finance_payables_valid_amount'
      t.check_constraint '(paid_at IS NULL) = (paid_by_id IS NULL)', name: 'finance_payables_payment_audit'
      t.check_constraint 'paid_at IS NULL OR voided_at IS NULL', name: 'finance_payables_payment_or_void'
    end

    create_table :finance_cash_entries do |t|
      t.references :account, null: false, foreign_key: true
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.references :reverses, foreign_key: { to_table: :finance_cash_entries }, index: { unique: true }
      t.string :source_key, null: false
      t.string :description, null: false
      t.bigint :amount_cents, null: false
      t.datetime :occurred_at, null: false
      t.timestamps
      t.index %i[account_id occurred_at], name: 'index_finance_cash_entries_period'
      t.index %i[account_id source_key], name: 'index_finance_cash_entries_source'
      t.check_constraint 'amount_cents <> 0', name: 'finance_cash_entries_nonzero_amount'
    end

    execute <<~SQL
      INSERT INTO finance_cash_entries
        (account_id, recorded_by_id, source_key, description, amount_cents, occurred_at, created_at, updated_at)
      SELECT account_id, paid_by_id, 'receivable/' || id, description, amount_cents, paid_at,
             CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
        FROM finance_receivables
       WHERE paid_at IS NOT NULL AND paid_by_id IS NOT NULL
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Preserve o histórico de caixa e estornos.'
  end
end
