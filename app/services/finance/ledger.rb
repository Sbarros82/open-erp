# frozen_string_literal: true

module Finance
  # Razao de uma conta: saldo anterior, movimentos do periodo e saldo acumulado.
  # Para conta sintetica, soma todas as analiticas abaixo dela.
  class Ledger
    Row = Struct.new(:date, :entry_number, :entry_id, :description, :memo, :cost_center, :debit, :credit, :balance,
                     keyword_init: true)

    attr_reader :chart_account, :from, :to

    def initialize(chart_account, from:, to:)
      @chart_account = chart_account
      @from = from
      @to = to
    end

    def account_ids
      @account_ids ||= [chart_account.id] + chart_account.descendant_ids
    end

    def opening_balance
      @opening_balance ||= signed(base_scope.where(finance_journal_entries: { date: ...from }))
    end

    def rows
      @rows ||= begin
        running = opening_balance
        base_scope.where(finance_journal_entries: { date: from..to })
                  .left_joins(:cost_center)
                  .select('finance_journal_lines.*, finance_journal_entries.date AS entry_date, ' \
                          'finance_journal_entries.number AS entry_number, ' \
                          'finance_journal_entries.description AS entry_description, ' \
                          'finance_cost_centers.name AS cost_center_name')
                  .order('finance_journal_entries.date, finance_journal_entries.number, finance_journal_lines.id')
                  .map do |line|
          running += sign * (line.debit - line.credit)
          Row.new(date: line.entry_date, entry_number: line.entry_number,
                  entry_id: line.journal_entry_id, description: line.entry_description,
                  memo: line.memo, cost_center: line.cost_center_name,
                  debit: line.debit, credit: line.credit, balance: running)
        end
      end
    end

    def total_debit
      rows.sum(&:debit)
    end

    def total_credit
      rows.sum(&:credit)
    end

    def closing_balance
      rows.last&.balance || opening_balance
    end

    private

    # Saldo positivo = saldo na natureza da conta (devedora para ativo/despesa, credora para os demais).
    def sign
      chart_account.debit_nature? ? 1 : -1
    end

    def signed(scope)
      sign * (scope.sum(:debit) - scope.sum(:credit))
    end

    def base_scope
      JournalLine.joins(:journal_entry).where(chart_account_id: account_ids)
    end
  end
end
