# frozen_string_literal: true

module Operations
  class DocumentItem < ApplicationRecord
    self.table_name = 'operations_document_items'

    belongs_to :document, class_name: 'Operations::Document', inverse_of: :items
    belongs_to :product
    validates :quantity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 100_000 }
    validates :unit_price_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 9_999_999_999 }
    validate :product_belongs_to_account

    def total_cents
      quantity.to_i * unit_price_cents.to_i
    end

    private

    def product_belongs_to_account
      errors.add(:product, 'não pertence a esta empresa') if product && document && product.account_id != document.account_id
    end
  end
end
