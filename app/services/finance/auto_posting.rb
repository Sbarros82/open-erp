# frozen_string_literal: true

module Finance
  # Gera o lançamento contábil de uma baixa do caixa (lote 008850) e estorna o lançamento
  # quando a baixa é estornada. Se a empresa ainda não instalou o plano de contas, não faz nada:
  # o contas a pagar/receber continua funcionando sozinho.
  class AutoPosting
    LOT = '008850'
    CASH_CODE = '1.1.01'

    def self.call(cash_entry)
      new(cash_entry).call
    end

    def initialize(cash_entry)
      @cash_entry = cash_entry
    end

    def call
      ActsAsTenant.with_tenant(Account.find(cash_entry.account_id)) do
        next unless ChartAccount.exists?

        cash_entry.reverses_id ? reverse_original : post
      end
    end

    private

    attr_reader :cash_entry

    def post
      title = settled_title
      event = cash_entry.amount_cents.positive? ? 'receipt' : 'payment'
      rule = PostingRule.for(event, origin_of(title))
      money = money_account
      return unless rule && money

      amount = BigDecimal(cash_entry.amount_cents.abs) / 100
      counterpart = { chart_account: rule.chart_account, cost_center: rule.cost_center, memo: party_name(title) }
      lines = if event == 'receipt'
                [{ chart_account: money, debit: amount }, counterpart.merge(credit: amount)]
              else
                [counterpart.merge(debit: amount), { chart_account: money, credit: amount }]
              end
      JournalEntry.create!(date: cash_entry.occurred_at.to_date, description: cash_entry.description, lot: LOT,
                           source: cash_entry, user: cash_entry.recorded_by, lines_attributes: lines)
    end

    def reverse_original
      original = JournalEntry.find_by(source: cash_entry.reverses, status: 'posted')
      original&.reverse!(date: cash_entry.occurred_at.to_date, user: cash_entry.recorded_by)
    end

    def money_account
      cash_entry.bank_account&.chart_account ||
        BankAccount.active.find_by(settlement_default: true)&.chart_account ||
        ChartAccount.find_by(code: CASH_CODE, analytic: true, active: true)
    end

    def settled_title
      kind, id = cash_entry.source_key.split('/', 2)
      case kind
      when 'receivable' then Receivable.find_by(id: id, account_id: cash_entry.account_id)
      when 'payable' then Payable.find_by(id: id, account_id: cash_entry.account_id)
      end
    end

    def origin_of(title)
      key = title&.source_key.to_s
      return 'clinic' if key.start_with?('clinic/')
      return 'education' if key.start_with?('education/')

      if key.start_with?('operations/document/')
        doc = Operations::Document.find_by(id: key.split('/').last, account_id: cash_entry.account_id)
        return doc.kind if doc
      end
      'other'
    end

    def party_name(title)
      case title
      when Receivable then title.customer&.name
      when Payable then title.supplier&.name
      end
    end
  end
end
