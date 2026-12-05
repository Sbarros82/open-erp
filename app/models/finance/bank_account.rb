# frozen_string_literal: true

module Finance
  # Conta bancaria ou caixa. Cada uma fica ligada a uma conta analitica do plano de contas;
  # se nenhuma for escolhida, o sistema cria uma conta filha em "Bancos conta movimento".
  class BankAccount < ApplicationRecord
    acts_as_tenant :account

    BANKS_PARENT_CODE = '1.1.02'
    OPENING_EQUITY_CODE = '3.2'

    belongs_to :chart_account, class_name: 'Finance::ChartAccount'
    has_one :opening_entry, -> { where(status: 'posted') }, class_name: 'Finance::JournalEntry', as: :source

    validates :name, presence: true
    validates :opening_balance, numericality: true
    validates :opening_date, presence: true, if: -> { opening_balance.to_d != 0 }
    validate :chart_account_must_be_analytic_asset

    before_validation :ensure_chart_account, on: :create
    after_save :keep_single_settlement_default, if: -> { saved_change_to_settlement_default? && settlement_default? }
    after_create :post_opening_balance

    scope :ordered, -> { order(:name) }
    scope :active, -> { where(active: true) }

    def balance(until_date = Date.current)
      lines = Finance::JournalLine.joins(:journal_entry)
                                  .where(chart_account_id: chart_account_id)
                                  .where(finance_journal_entries: { date: ..until_date })
      lines.sum(:debit) - lines.sum(:credit)
    end

    def label
      [name, bank_name.presence, agency.presence && "ag. #{agency}", account_number.presence && "cc #{account_number}"]
        .compact.join(' · ')
    end

    private

    def keep_single_settlement_default
      self.class.where.not(id: id).where(settlement_default: true).update_all(settlement_default: false)
    end

    def ensure_chart_account
      return if chart_account_id.present? || name.blank?

      parent = Finance::ChartAccount.find_by(code: BANKS_PARENT_CODE)
      return errors.add(:base, 'Instale o plano de contas padrão antes de cadastrar contas bancárias') unless parent

      self.chart_account = Finance::ChartAccount.create!(
        parent: parent, code: parent.next_child_code, name: name, kind: 'asset', analytic: true
      )
    end

    def chart_account_must_be_analytic_asset
      return unless chart_account

      errors.add(:chart_account, 'precisa ser uma conta analítica do Ativo') unless chart_account.analytic? && chart_account.kind == 'asset'
    end

    def post_opening_balance
      amount = opening_balance.to_d
      return if amount.zero?

      equity = Finance::ChartAccount.find_by(code: OPENING_EQUITY_CODE)
      return unless equity&.analytic?

      bank_line = { chart_account: chart_account, debit: [amount, 0].max, credit: [-amount, 0].max }
      equity_line = { chart_account: equity, debit: [-amount, 0].max, credit: [amount, 0].max }
      Finance::JournalEntry.create!(
        date: opening_date, description: "Saldo inicial - #{name}", source: self, lot: '009000',
        lines_attributes: [bank_line, equity_line]
      )
    end
  end
end
