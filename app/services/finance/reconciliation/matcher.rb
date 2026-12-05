# frozen_string_literal: true

module Finance
  module Reconciliation
    # Procura com o que uma linha do extrato pode ser casada:
    # - uma baixa já registrada no caixa (mesmo valor, data próxima) ainda não conciliada;
    # - um título em aberto (mesmo valor, vencimento próximo), que será baixado na data do extrato.
    # Cada candidato ganha uma pontuação; nome do cliente/fornecedor no histórico pesa a favor.
    class Matcher
      Candidate = Struct.new(:kind, :record, :score, :label, :days, :name_match, keyword_init: true) do
        def key
          "#{kind}:#{record.id}"
        end
      end

      CASH_WINDOW = 5
      TITLE_WINDOW_BEFORE = 30 # extrato até 30 dias depois do vencimento (pagou atrasado)
      TITLE_WINDOW_AFTER = 10  # ou até 10 dias antes (pagou adiantado)

      def initialize(line)
        @line = line
      end

      def candidates
        @candidates ||= (cash_candidates + title_candidates).sort_by { |c| -c.score }.first(5)
      end

      # Sugestão forte: um único candidato, ou o melhor com nome no histórico e os outros sem.
      def strong
        best, second = candidates
        return unless best
        return best if second.nil? && (best.days <= 3 || best.name_match)
        return best if best.name_match && !second.name_match

        nil
      end

      private

      attr_reader :line

      def history
        @history ||= ReconciliationRule.normalize("#{line.name} #{line.memo}")
      end

      def cash_candidates
        taken = StatementLine.where.not(cash_entry_id: nil).select(:cash_entry_id)
        reversed = CashEntry.where.not(reverses_id: nil).select(:reverses_id)
        CashEntry.where(account_id: line.account_id, amount_cents: line.amount_cents, reverses_id: nil)
                 .where(occurred_at: (line.posted_on - CASH_WINDOW).beginning_of_day..(line.posted_on + CASH_WINDOW).end_of_day)
                 .where(bank_account_id: [nil, line.bank_account_id])
                 .where.not(id: taken).where.not(id: reversed)
                 .limit(10).map do |entry|
          days = (entry.occurred_at.to_date - line.posted_on).abs
          name = name_in_history?(party_of_cash(entry))
          Candidate.new(kind: 'cash_entry', record: entry, days: days, name_match: name,
                        score: 100 - (days * 5) + (name ? 30 : 0),
                        label: "Baixa já registrada: #{entry.description} (#{I18n.l(entry.occurred_at.to_date)})")
        end
      end

      def title_candidates
        scope = line.credit? ? Receivable.includes(:customer) : Payable.includes(:supplier)
        scope.where(account_id: line.account_id, amount_cents: line.amount_cents.abs, paid_at: nil, voided_at: nil)
             .where(due_on: (line.posted_on - TITLE_WINDOW_BEFORE)..(line.posted_on + TITLE_WINDOW_AFTER))
             .limit(10).map do |title|
          party = line.credit? ? title.customer&.name : title.supplier&.name
          days = (title.due_on - line.posted_on).abs
          name = name_in_history?(party)
          Candidate.new(kind: line.credit? ? 'receivable' : 'payable', record: title, days: days, name_match: name,
                        score: 80 - [days, 30].min + (name ? 40 : 0),
                        label: "#{line.credit? ? 'Receber de' : 'Pagar a'} #{party}: #{title.description} " \
                               "(parcela #{title.installment_number}, venc. #{I18n.l(title.due_on)})")
        end
      end

      def party_of_cash(entry)
        kind, id = entry.source_key.split('/', 2)
        case kind
        when 'receivable' then Receivable.find_by(id: id, account_id: line.account_id)&.customer&.name
        when 'payable' then Payable.find_by(id: id, account_id: line.account_id)&.supplier&.name
        end
      end

      # Considera que o nome aparece se o primeiro e o último nome (com 3+ letras) estão no histórico.
      def name_in_history?(name)
        words = ReconciliationRule.normalize(name).split.select { |w| w.size >= 3 }
        return false if words.empty?

        [words.first, words.last].uniq.all? { |w| history.include?(w) }
      end
    end
  end
end
