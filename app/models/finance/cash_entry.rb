# frozen_string_literal: true

module Finance
  class CashEntry < ApplicationRecord
    self.table_name = 'finance_cash_entries'

    belongs_to :account
    belongs_to :recorded_by, class_name: 'User'
    belongs_to :reverses, class_name: 'Finance::CashEntry', optional: true
    belongs_to :bank_account, class_name: 'Finance::BankAccount', optional: true
    has_one :journal_entry, -> { where(lot: Finance::AutoPosting::LOT) }, class_name: 'Finance::JournalEntry', as: :source

    def name
      description
    end
    validates :source_key, :description, :occurred_at, presence: true
    validates :amount_cents, numericality: { only_integer: true, other_than: 0 }
    validate :matches_reversal

    private

    def matches_reversal
      return unless reverses

      unless reverses.reverses_id.nil? && reverses.account_id == account_id &&
             reverses.source_key == source_key && amount_cents && reverses.amount_cents == -amount_cents
        errors.add(:reverses, 'não corresponde ao lançamento original')
      end
    end
  end
end
