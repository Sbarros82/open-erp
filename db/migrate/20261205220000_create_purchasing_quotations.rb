# frozen_string_literal: true

# Cotação com fornecedores: estoque mínimo, pedido de cotação, respostas de cada fornecedor.
class CreatePurchasingQuotations < ActiveRecord::Migration[7.2]
  def change
    add_column :products, :min_stock, :integer
    add_column :products, :reorder_quantity, :integer

    create_table :purchasing_quotations do |t|
      t.references :account, null: false, foreign_key: true
      t.integer :number, null: false
      t.string :status, null: false, default: 'draft'
      t.string :origin, null: false, default: 'manual'
      t.references :created_by, foreign_key: { to_table: :users }
      t.date :respond_by, null: false
      t.text :notes
      t.datetime :sent_at
      t.bigint :awarded_invite_id
      t.references :purchase_document, foreign_key: { to_table: :operations_documents }
      t.timestamps
      t.index %i[account_id number], unique: true
      t.check_constraint "status IN ('draft', 'sent', 'closed', 'cancelled')", name: 'purchasing_quotations_status'
    end

    create_table :purchasing_quotation_items do |t|
      t.references :quotation, null: false, foreign_key: { to_table: :purchasing_quotations }
      t.references :product, null: false, foreign_key: true
      t.integer :quantity, null: false
      t.timestamps
      t.index %i[quotation_id product_id], unique: true, name: 'idx_purchasing_quotation_items_product'
      t.check_constraint 'quantity > 0', name: 'purchasing_quotation_items_positive'
    end

    create_table :purchasing_quotation_invites do |t|
      t.references :quotation, null: false, foreign_key: { to_table: :purchasing_quotations }
      t.references :supplier, null: false, foreign_key: true
      t.datetime :sent_at
      t.datetime :viewed_at
      t.datetime :responded_at
      t.integer :delivery_days
      t.string :payment_terms
      t.text :notes
      t.timestamps
      t.index %i[quotation_id supplier_id], unique: true, name: 'idx_purchasing_quotation_invites_supplier'
    end

    create_table :purchasing_quotation_prices do |t|
      t.references :invite, null: false, foreign_key: { to_table: :purchasing_quotation_invites }
      t.references :item, null: false, foreign_key: { to_table: :purchasing_quotation_items }
      t.bigint :unit_price_cents
      t.timestamps
      t.index %i[invite_id item_id], unique: true, name: 'idx_purchasing_quotation_prices_item'
      t.check_constraint 'unit_price_cents IS NULL OR unit_price_cents > 0', name: 'purchasing_quotation_prices_positive'
    end

    add_foreign_key :purchasing_quotations, :purchasing_quotation_invites, column: :awarded_invite_id
  end
end
