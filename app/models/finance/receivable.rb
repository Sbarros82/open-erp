# frozen_string_literal: true

module Finance
  class Receivable < ApplicationRecord
    self.table_name = 'finance_receivables'

    belongs_to :account
    belongs_to :customer
    belongs_to :paid_by, class_name: 'User', optional: true
    validates :source_key, :description, :due_on, presence: true
    validates :amount_cents, :installment_number, numericality: { only_integer: true, greater_than: 0 }
    validate :customer_belongs_to_account

    def record_payment!(user:)
      raise ArgumentError, 'Empresa inválida para a baixa.' unless user.account&.id == account_id

      with_lock do
        update!(paid_at: Time.current, paid_by: user) unless paid_at?
        self
      end
    end

    private

    def customer_belongs_to_account
      errors.add(:customer, 'não pertence a esta empresa') if customer && customer.account_id != account_id
    end
  end
end
