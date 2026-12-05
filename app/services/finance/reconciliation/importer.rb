# frozen_string_literal: true

module Finance
  module Reconciliation
    # Importa um OFX para um banco. Linhas já importadas (mesmo FITID no mesmo banco) são puladas,
    # então reimportar o mesmo arquivo ou um período sobreposto não duplica nada.
    # Depois aplica as regras automáticas (tarifas, IOF...).
    class Importer
      MAX_BYTES = 5.megabytes

      Result = Struct.new(:statement, :imported, :skipped, :auto_posted, keyword_init: true)

      def self.call(...)
        new(...).call
      end

      def initialize(bank_account:, io:, file_name:, user:)
        @bank_account = bank_account
        @io = io
        @file_name = file_name.to_s.first(200).presence || 'extrato.ofx'
        @user = user
      end

      def call
        raw = @io.read(MAX_BYTES + 1).to_s
        raise OfxParser::ParseError, 'Arquivo grande demais (máximo 5 MB).' if raw.bytesize > MAX_BYTES

        parsed = OfxParser.parse(raw)
        statement = nil
        imported = []
        StatementLine.transaction do
          statement = BankStatement.create!(bank_account: @bank_account, imported_by: @user, file_name: @file_name,
                                            starts_on: parsed.starts_on, ends_on: parsed.ends_on,
                                            ledger_balance_cents: parsed.ledger_balance_cents)
          known = StatementLine.where(bank_account_id: @bank_account.id, fitid: parsed.transactions.map(&:fitid)).pluck(:fitid).to_set
          parsed.transactions.uniq(&:fitid).each do |trx|
            next if known.include?(trx.fitid)

            imported << StatementLine.create!(bank_statement: statement, bank_account: @bank_account, fitid: trx.fitid,
                                              posted_on: trx.posted_on, amount_cents: trx.amount_cents,
                                              name: trx.name, memo: trx.memo)
          end
          statement.update!(lines_count: imported.size, skipped_count: parsed.transactions.size - imported.size)
        end
        auto_posted = apply_rules(imported)
        Result.new(statement: statement, imported: imported.size, skipped: statement.skipped_count, auto_posted: auto_posted)
      end

      private

      def apply_rules(lines)
        ReconciliationRule.install_defaults!
        rules = ReconciliationRule.includes(:chart_account, :cost_center).to_a
        lines.count do |line|
          rule = rules.find { |r| r.matches?(line) }
          next false unless rule

          Reconciler.new(line, user: @user).post_to_account!(rule.chart_account, cost_center: rule.cost_center, rule: rule)
          true
        rescue ActiveRecord::RecordInvalid
          false # período fechado, por exemplo: a linha fica pendente para revisão
        end
      end
    end
  end
end
