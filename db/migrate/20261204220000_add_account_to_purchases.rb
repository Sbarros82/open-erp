# frozen_string_literal: true

# O PurchasesController filtra compras por account_id, mas a coluna nunca foi criada,
# o que quebrava a tela de Compras (PG::UndefinedColumn).
class AddAccountToPurchases < ActiveRecord::Migration[7.0]
  def change
    return if column_exists?(:purchases, :account_id)

    add_column :purchases, :account_id, :bigint
    add_index :purchases, :account_id
  end
end
