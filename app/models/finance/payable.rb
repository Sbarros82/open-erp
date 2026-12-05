# frozen_string_literal: true

module Finance
  class Payable < ApplicationRecord
    include Settleable

    self.table_name = 'finance_payables'

    belongs_to :account
    belongs_to :supplier
    belongs_to :paid_by, class_name: 'User', optional: true
    validates :source_key, :description, :due_on, presence: true
    validates :amount_cents, :installment_number, numericality: { only_integer: true, greater_than: 0 }
    validate :supplier_belongs_to_account

    private

    def cash_source_key
      "payable/#{id}"
    end

    def payment_sign
      -1
    end

    def supplier_belongs_to_account
      errors.add(:supplier, 'não pertence a esta empresa') if supplier && supplier.account_id != account_id
    end
  end
end
