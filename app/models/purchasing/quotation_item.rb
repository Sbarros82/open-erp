# frozen_string_literal: true

module Purchasing
  class QuotationItem < ApplicationRecord
    belongs_to :quotation, class_name: 'Purchasing::Quotation', inverse_of: :items
    belongs_to :product

    validates :quantity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 100_000 }
    validates :product_id, uniqueness: { scope: :quotation_id }
    validate :product_belongs_to_account

    private

    def product_belongs_to_account
      errors.add(:product, 'não pertence a esta empresa') if product && quotation && product.account_id != quotation.account_id
    end
  end
end
