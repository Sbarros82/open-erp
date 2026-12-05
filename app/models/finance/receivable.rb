# frozen_string_literal: true

module Finance
  class Receivable < ApplicationRecord
    include Settleable
    self.table_name = 'finance_receivables'

    belongs_to :account
    belongs_to :customer
    belongs_to :paid_by, class_name: 'User', optional: true
    validates :source_key, :description, :due_on, presence: true
    validates :amount_cents, :installment_number, numericality: { only_integer: true, greater_than: 0 }
    validate :customer_belongs_to_account

    private

    def cash_source_key
      "receivable/#{id}"
    end

    def payment_sign
      1
    end

    def customer_belongs_to_account
      errors.add(:customer, 'não pertence a esta empresa') if customer && customer.account_id != account_id
    end
  end
end
