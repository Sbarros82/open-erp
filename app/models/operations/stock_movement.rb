# frozen_string_literal: true

module Operations
  class StockMovement < ApplicationRecord
    self.table_name = 'operations_stock_movements'

    class InsufficientStock < StandardError; end
    class InvalidMovement < StandardError; end

    belongs_to :account
    belongs_to :product
    belongs_to :recorded_by, class_name: 'User'
    validates :quantity_delta, numericality: { only_integer: true, other_than: 0 }
    validates :source_key, :description, :occurred_at, presence: true
    validate :references_belong_to_account

    def self.balance_for(account_id:, product_id:)
      where(account_id: account_id, product_id: product_id).sum(:quantity_delta)
    end

    def self.record_locked!(account_id:, product:, user:, source_key:, delta:, description:)
      # Called inside the caller's transaction with the product row already locked.
      if delta.negative? && balance_for(account_id: account_id, product_id: product.id) + delta < 0
        raise InsufficientStock, "Estoque insuficiente para #{product.name}."
      end

      account = user.account
      raise InvalidMovement, "Empresa inválida para esta movimentação." unless account&.id == account_id

      create!(account: account, product: product, recorded_by: user, source_key: source_key,
              description: description, quantity_delta: delta, occurred_at: Time.current)
    end

    private

    def references_belong_to_account
      errors.add(:product, 'não pertence a esta empresa') if product && product.account_id != account_id
      if recorded_by_id && !Account.exists?(id: account_id, user_id: recorded_by_id)
        errors.add(:recorded_by, 'não pertence a esta empresa')
      end
    end
  end
end
