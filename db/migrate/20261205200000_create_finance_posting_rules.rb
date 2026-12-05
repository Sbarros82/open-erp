# frozen_string_literal: true

# Lançamento padrão: regras que dizem em qual conta contábil cada baixa é lançada.
class CreateFinancePostingRules < ActiveRecord::Migration[7.2]
  def change
    create_table :finance_posting_rules do |t|
      t.references :account, null: false, foreign_key: true
      t.string :event, null: false
      t.string :origin, null: false
      t.references :chart_account, null: false, foreign_key: { to_table: :finance_chart_accounts }
      t.references :cost_center, foreign_key: { to_table: :finance_cost_centers }
      t.timestamps
      t.index %i[account_id event origin], unique: true, name: 'idx_finance_posting_rules_identity'
      t.check_constraint "event IN ('receipt', 'payment')", name: 'finance_posting_rules_valid_event'
    end

    add_column :finance_bank_accounts, :settlement_default, :boolean, null: false, default: false
    add_reference :finance_cash_entries, :bank_account, foreign_key: { to_table: :finance_bank_accounts }
  end
end
