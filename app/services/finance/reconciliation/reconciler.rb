# frozen_string_literal: true

module Finance
  module Reconciliation
    # Ações sobre uma linha do extrato. Tudo roda numa transação e trava a linha,
    # para dois cliques ou duas pessoas não conciliarem a mesma linha duas vezes.
    class Reconciler
      class Error < StandardError; end

      LOT = '008860'

      def initialize(line, user:)
        @line = line
        @user = user
      end

      # kind: 'cash_entry' | 'receivable' | 'payable'
      def match!(kind, id)
        lock_pending do
          entry = case kind
                  when 'cash_entry' then match_cash_entry(id)
                  when 'receivable' then settle(Receivable, id)
                  when 'payable' then settle(Payable, id)
                  else raise Error, 'Escolha uma sugestão válida.'
                  end
          finish!('matched', cash_entry: entry)
        end
      end

      def post_to_account!(chart_account, cost_center: nil, rule: nil)
        lock_pending do
          raise Error, 'Escolha uma conta analítica.' unless chart_account&.analytic?

          amount = line.amount.abs
          counterpart = { chart_account: chart_account, cost_center: cost_center, memo: line.memo.presence }
          bank = { chart_account: line.bank_account.chart_account }
          lines = line.credit? ? [bank.merge(debit: amount), counterpart.merge(credit: amount)]
                               : [counterpart.merge(debit: amount), bank.merge(credit: amount)]
          entry = JournalEntry.create!(date: line.posted_on, description: "Extrato #{line.bank_account.name}: #{line.description}".first(255),
                                       lot: LOT, source: line, user: @user, lines_attributes: lines)
          finish!('posted', journal_entry: entry, reconciliation_rule: rule)
        end
      end

      def ignore!
        lock_pending { finish!('ignored') }
      end

      # Volta a linha para pendente. Lançamento direto é estornado; uma baixa casada continua
      # existindo (para desfazer a baixa, use "Estornar baixa" no contas a pagar/receber).
      def undo!
        line.with_lock do
          raise Error, 'Esta linha já está pendente.' if line.status == 'pending'

          line.journal_entry.reverse!(date: Date.current, user: @user) if line.status == 'posted' && line.journal_entry&.reversible?
          line.update!(status: 'pending', cash_entry: nil, journal_entry: nil, reconciliation_rule: nil,
                       reconciled_by: nil, reconciled_at: nil)
        end
      end

      private

      attr_reader :line

      def lock_pending
        line.with_lock do
          raise Error, 'Esta linha já foi tratada.' unless line.status == 'pending'

          yield
        end
      end

      def finish!(status, **attrs)
        line.update!(status: status, reconciled_by: @user, reconciled_at: Time.current, **attrs)
      end

      def settle(model, id)
        title = model.where(account_id: line.account_id).find(id)
        expected = line.credit? ? model == Receivable : model == Payable
        raise Error, 'O tipo do título não bate com a linha do extrato.' unless expected
        raise Error, 'O valor do título é diferente do extrato.' unless title.amount_cents == line.amount_cents.abs

        title.record_payment!(user: @user, occurred_at: line.posted_on.in_time_zone.change(hour: 12), bank_account: line.bank_account)
        CashEntry.where(account_id: line.account_id, source_key: "#{model.name.demodulize.downcase}/#{title.id}", reverses_id: nil)
                 .order(id: :desc).first!
      rescue Settleable::InvalidTransition => e
        raise Error, e.message
      end

      def match_cash_entry(id)
        entry = CashEntry.where(account_id: line.account_id, reverses_id: nil).find(id)
        raise Error, 'O valor da baixa é diferente do extrato.' unless entry.amount_cents == line.amount_cents
        raise Error, 'Esta baixa já foi conciliada.' if StatementLine.exists?(cash_entry_id: entry.id)

        move_to_statement_bank(entry) if entry.bank_account_id != line.bank_account_id
        entry
      end

      # A baixa foi lançada no banco padrão (ou no caixa), mas o dinheiro passou neste banco:
      # transfere o valor na contabilidade e corrige o banco da baixa.
      def move_to_statement_bank(entry)
        posted = JournalEntry.find_by(source: entry, status: 'posted')
        target = line.bank_account.chart_account
        if posted
          money_line = posted.lines.find { |l| entry.amount_cents.positive? ? l.debit.to_d.positive? : l.credit.to_d.positive? }
          if money_line && money_line.chart_account_id != target.id
            amount = line.amount.abs
            from = { chart_account_id: money_line.chart_account_id }
            to = { chart_account: target }
            lines = entry.amount_cents.positive? ? [to.merge(debit: amount), from.merge(credit: amount)]
                                                 : [from.merge(debit: amount), to.merge(credit: amount)]
            JournalEntry.create!(date: line.posted_on, description: "Ajuste de banco na conciliação: #{entry.description}".first(255),
                                 lot: LOT, source: line, user: @user, lines_attributes: lines)
          end
        end
        entry.update!(bank_account: line.bank_account)
      end
    end
  end
end
