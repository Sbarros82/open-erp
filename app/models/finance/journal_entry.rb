# frozen_string_literal: true

module Finance
  # Lancamento contabil em partidas dobradas: a soma dos debitos e sempre igual a dos creditos.
  # Lancamentos nao sao apagados; para corrigir, faz-se o estorno (lancamento inverso).
  class JournalEntry < ApplicationRecord
    acts_as_tenant :account

    STATUSES = { 'posted' => 'Lançado', 'reversed' => 'Estornado' }.freeze

    # Lotes, como no SIGACTB: separam a origem dos lancamentos.
    LOTS = {
      '000001' => 'Manual',
      '008850' => 'Financeiro',
      '008860' => 'Conciliação bancária',
      '009000' => 'Saldos iniciais'
    }.freeze

    belongs_to :source, polymorphic: true, optional: true
    belongs_to :user, optional: true
    belongs_to :reversal_of, class_name: 'Finance::JournalEntry', optional: true
    has_one :reversal, class_name: 'Finance::JournalEntry', foreign_key: :reversal_of_id, inverse_of: :reversal_of
    has_many :lines, class_name: 'Finance::JournalLine', dependent: :destroy, inverse_of: :journal_entry

    accepts_nested_attributes_for :lines, allow_destroy: true,
                                          reject_if: lambda { |attrs|
                                            attrs['chart_account_id'].blank? && attrs['chart_account'].blank? &&
                                              attrs['debit'].to_d.zero? && attrs['credit'].to_d.zero?
                                          }

    validates :date, :description, presence: true
    validates :status, inclusion: { in: STATUSES.keys }
    validates :lot, presence: true
    validate :balanced
    validate :period_open, if: -> { new_record? || date_changed? || lines.any?(&:changed?) }

    before_create :assign_number

    scope :ordered, -> { order(date: :desc, number: :desc) }
    scope :posted, -> { where(status: 'posted') }

    def active_lines
      lines.reject(&:marked_for_destruction?)
    end

    def total_debit
      active_lines.sum { |l| l.debit.to_d }
    end

    def total_credit
      active_lines.sum { |l| l.credit.to_d }
    end

    def status_label
      STATUSES[status]
    end

    def lot_label
      "#{lot} - #{LOTS.fetch(lot, 'Outros')}"
    end

    def manual?
      source_type.nil? && reversal_of_id.nil?
    end

    def editable?
      manual? && status == 'posted'
    end

    def reversible?
      status == 'posted' && reversal_of_id.nil?
    end

    # Cria o lancamento inverso e marca este como estornado.
    def reverse!(date: Date.current, user: nil)
      raise ActiveRecord::RecordInvalid, self unless reversible?

      transaction do
        reversed = self.class.create!(
          date: date, description: "Estorno do lançamento nº #{number} - #{description}",
          reversal_of: self, user: user, lot: lot,
          lines_attributes: lines.map do |l|
            { chart_account_id: l.chart_account_id, cost_center_id: l.cost_center_id,
              debit: l.credit, credit: l.debit, memo: l.memo }
          end
        )
        update!(status: 'reversed')
        reversed
      end
    end

    private

    def assign_number
      self.number ||= (self.class.where(account_id: account_id).maximum(:number) || 0) + 1
    end

    def period_open
      return unless date

      errors.add(:date, "está num período contábil fechado (#{I18n.l(date, format: '%m/%Y')})") if AccountingPeriod.closed_on?(date)
    end

    def balanced
      kept = active_lines
      if kept.size < 2
        errors.add(:base, 'O lançamento precisa de pelo menos duas linhas (débito e crédito)')
        return
      end
      if total_debit.zero?
        errors.add(:base, 'O lançamento não tem valor')
        return
      end
      return if total_debit == total_credit

      errors.add(:base, "Débitos (#{format('%.2f', total_debit)}) e créditos (#{format('%.2f', total_credit)}) não batem")
    end
  end
end
