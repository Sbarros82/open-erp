# frozen_string_literal: true

module Purchasing
  class QuotationPrice < ApplicationRecord
    belongs_to :invite, class_name: 'Purchasing::QuotationInvite', inverse_of: :prices
    belongs_to :item, class_name: 'Purchasing::QuotationItem'

    validates :unit_price_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 9_999_999_999 }, allow_nil: true
  end
end
