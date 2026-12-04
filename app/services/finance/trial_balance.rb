# frozen_string_literal: true

module Finance
  # Balancete de verificacao: para cada conta, saldo anterior, debitos, creditos e saldo atual
  # no periodo. Contas sinteticas somam as analiticas abaixo delas.
  class TrialBalance
    Row = Struct.new(:account, :opening, :debit, :credit, :closing, keyword_init: true) do
      def blank?
        opening.zero? && debit.zero? && credit.zero?
      end
    end

    attr_reader :from, :to

    def initialize(from:, to:)
      @from = from
      @to = to
    end

    def rows(hide_empty: true)
      list = accounts.map { |acc| build_row(acc) }
      hide_empty ? list.reject(&:blank?) : list
    end

    # Num livro em partidas dobradas, o total de debitos do periodo e igual ao de creditos.
    def totals
      { debit: period_sums.values.sum { |v| v[:debit] }, credit: period_sums.values.sum { |v| v[:credit] } }
    end

    def balanced?
      totals[:debit] == totals[:credit]
    end

    private

    def accounts
      @accounts ||= ChartAccount.ordered.to_a
    end

    def build_row(acc)
      ids = if acc.analytic?
              [acc.id]
            else
              accounts.select { |a| a.analytic? && a.code.start_with?("#{acc.code}.") }.map(&:id)
            end
      sign = acc.debit_nature? ? 1 : -1
      before = sum_for(before_sums, ids)
      period = sum_for(period_sums, ids)
      opening = sign * (before[:debit] - before[:credit])
      Row.new(account: acc, opening: opening, debit: period[:debit], credit: period[:credit],
              closing: opening + (sign * (period[:debit] - period[:credit])))
    end

    def sum_for(sums, ids)
      ids.each_with_object({ debit: 0.to_d, credit: 0.to_d }) do |id, acc|
        next unless sums[id]

        acc[:debit] += sums[id][:debit]
        acc[:credit] += sums[id][:credit]
      end
    end

    def before_sums
      @before_sums ||= grouped(JournalLine.joins(:journal_entry).where(finance_journal_entries: { date: ...from }))
    end

    def period_sums
      @period_sums ||= grouped(JournalLine.joins(:journal_entry).where(finance_journal_entries: { date: from..to }))
    end

    # Filtra pelas contas do tenant atual (as linhas nao tem account_id proprio).
    def grouped(scope)
      scope.where(chart_account_id: accounts.map(&:id)).group(:chart_account_id).pluck(:chart_account_id, Arel.sql('SUM(debit)'), Arel.sql('SUM(credit)'))
           .to_h { |id, d, c| [id, { debit: d.to_d, credit: c.to_d }] }
    end
  end
end
