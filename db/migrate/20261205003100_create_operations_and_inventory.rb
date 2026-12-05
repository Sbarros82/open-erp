# frozen_string_literal: true

class CreateOperationsAndInventory < ActiveRecord::Migration[7.2]
  def change
    create_table :operations_documents do |t|
      t.references :account, null: false, foreign_key: true
      t.references :customer, foreign_key: true
      t.references :supplier, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.references :confirmed_by, foreign_key: { to_table: :users }
      t.references :cancelled_by, foreign_key: { to_table: :users }
      t.string :kind, null: false
      t.date :first_due_on, null: false
      t.integer :installments, null: false, default: 1
      t.datetime :confirmed_at
      t.datetime :cancelled_at
      t.timestamps
      t.index %i[account_id kind id], name: 'index_operations_documents_listing'
      t.check_constraint "(kind = 'purchase' AND supplier_id IS NOT NULL AND customer_id IS NULL) OR " \
                         "(kind = 'sale' AND customer_id IS NOT NULL AND supplier_id IS NULL)",
                         name: 'operations_documents_valid_counterparty'
      t.check_constraint 'installments BETWEEN 1 AND 24', name: 'operations_documents_valid_installments'
      t.check_constraint '(confirmed_at IS NULL) = (confirmed_by_id IS NULL)', name: 'operations_documents_confirm_audit'
      t.check_constraint '(cancelled_at IS NULL) = (cancelled_by_id IS NULL)', name: 'operations_documents_cancel_audit'
    end

    create_table :operations_document_items do |t|
      t.references :document, null: false, foreign_key: { to_table: :operations_documents }
      t.references :product, null: false, foreign_key: true
      t.integer :quantity, null: false
      t.bigint :unit_price_cents, null: false
      t.timestamps
      t.index %i[document_id product_id], unique: true, name: 'index_operations_document_items_product'
      t.check_constraint 'quantity > 0 AND unit_price_cents > 0', name: 'operations_document_items_positive_values'
    end

    create_table :operations_stock_movements do |t|
      t.references :account, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.string :source_key, null: false
      t.string :description, null: false
      t.bigint :quantity_delta, null: false
      t.datetime :occurred_at, null: false
      t.timestamps
      t.index %i[account_id source_key], unique: true, name: 'index_operations_stock_movements_source'
      t.index %i[account_id product_id], name: 'index_operations_stock_movements_position'
      t.check_constraint 'quantity_delta <> 0', name: 'operations_stock_movements_nonzero'
    end
  end
end
