# frozen_string_literal: true

class Purchase < ApplicationRecord
  belongs_to :account
  has_many :purchase_products, inverse_of: :purchase, dependent: :destroy
  accepts_nested_attributes_for :purchase_products, reject_if: :all_blank, allow_destroy: true
  validate :company_references

  private

  def company_references
    return unless account_id

    if supplier_id && !Supplier.where(account_id: account_id).exists?(id: supplier_id)
      errors.add(:supplier_id, 'não pertence a esta empresa')
    end

    purchase_products.reject(&:marked_for_destruction?).each do |item|
      item.account_id = account_id if item.new_record? && item.account_id.nil?
      next if item.account_id == account_id && Product.where(account_id: account_id).exists?(id: item.product_id)

      errors.add(:purchase_products, 'devem pertencer a esta empresa')
    end
  end
end
