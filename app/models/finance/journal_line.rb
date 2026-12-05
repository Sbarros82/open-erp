# frozen_string_literal: true

module Finance
  # Linha de um lancamento: um debito OU um credito numa conta analitica.
  class JournalLine < ApplicationRecord
    belongs_to :journal_entry, class_name: 'Finance::JournalEntry', inverse_of: :lines
    belongs_to :chart_account, class_name: 'Finance::ChartAccount'
    belongs_to :cost_center, class_name: 'Finance::CostCenter', optional: true

    # Campo deixado em branco no formulario vale zero.
    before_validation { self.debit ||= 0; self.credit ||= 0 }

    validates :debit, :credit, numericality: { greater_than_or_equal_to: 0 }
    validate :one_side_only
    validate :analytic_account

    def amount
      debit.to_d.positive? ? debit : credit
    end

    def side
      debit.to_d.positive? ? 'D' : 'C'
    end

    private

    def one_side_only
      d = debit.to_d
      c = credit.to_d
      errors.add(:base, 'Informe valor no débito ou no crédito') if d.zero? && c.zero?
      errors.add(:base, 'Uma linha não pode ter débito e crédito ao mesmo tempo') if d.positive? && c.positive?
    end

    def analytic_account
      return unless chart_account

      errors.add(:chart_account, "#{chart_account.code} é sintética e não recebe lançamentos") unless chart_account.analytic?
      errors.add(:chart_account, "#{chart_account.code} está inativa") unless chart_account.active?
    end
  end
end
