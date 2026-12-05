# frozen_string_literal: true

module Finance
  # Linha do extrato. Fica pendente até ser casada com uma baixa (matched), lançada direto
  # numa conta (posted) ou ignorada.
  class StatementLine < ApplicationRecord
    acts_as_tenant :account

    STATUSES = { 'pending' => 'Pendente', 'matched' => 'Conciliada', 'posted' => 'Lançada', 'ignored' => 'Ignorada' }.freeze

    belongs_to :bank_statement, class_name: 'Finance::BankStatement'
    belongs_to :bank_account, class_name: 'Finance::BankAccount'
    belongs_to :cash_entry, class_name: 'Finance::CashEntry', optional: true
    belongs_to :journal_entry, class_name: 'Finance::JournalEntry', optional: true
    belongs_to :reconciliation_rule, class_name: 'Finance::ReconciliationRule', optional: true
    belongs_to :reconciled_by, class_name: 'User', optional: true

    validates :fitid, :posted_on, presence: true
    validates :status, inclusion: { in: STATUSES.keys }
    validates :amount_cents, numericality: { only_integer: true, other_than: 0 }

    scope :pending, -> { where(status: 'pending') }
    scope :ordered, -> { order(:posted_on, :id) }

    def credit?
      amount_cents.positive?
    end

    def amount
      BigDecimal(amount_cents) / 100
    end

    def description
      [name, memo].compact_blank.uniq.join(' · ')
    end

    def status_label
      STATUSES[status]
    end
  end
end
