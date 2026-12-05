# frozen_string_literal: true

require 'csv'

module Finance
  # Razao e balancete, na tela e em CSV.
  class ReportsController < BaseController
    def ledger
      @chart_accounts = ChartAccount.ordered
      @chart_account = ChartAccount.find_by(id: params[:chart_account_id])
      @ledger = Ledger.new(@chart_account, from: period_from, to: period_to) if @chart_account

      respond_to do |format|
        format.html
        format.csv do
          return head :bad_request unless @ledger

          send_data ledger_csv, filename: csv_filename("razao-#{@chart_account.code}"), type: 'text/csv'
        end
      end
    end

    def trial_balance
      @trial_balance = TrialBalance.new(from: period_from, to: period_to)
      @rows = @trial_balance.rows(hide_empty: params[:all] != '1')

      respond_to do |format|
        format.html
        format.csv { send_data trial_balance_csv, filename: csv_filename('balancete'), type: 'text/csv' }
      end
    end

    private

    def money(value)
      format('%.2f', value).tr('.', ',')
    end

    def ledger_csv
      CSV.generate(col_sep: ';') do |csv|
        csv << ['Razão', @chart_account.label, "#{l(period_from)} a #{l(period_to)}"]
        csv << ['Data', 'Lançamento', 'Histórico', 'Complemento', 'Centro de custo', 'Débito', 'Crédito', 'Saldo']
        csv << ['', '', 'Saldo anterior', '', '', '', '', money(@ledger.opening_balance)]
        @ledger.rows.each do |r|
          csv << [l(r.date), r.entry_number, r.description, r.memo, r.cost_center, money(r.debit), money(r.credit),
                  money(r.balance)]
        end
        csv << ['', '', 'Totais', '', '', money(@ledger.total_debit), money(@ledger.total_credit),
                money(@ledger.closing_balance)]
      end
    end

    def trial_balance_csv
      CSV.generate(col_sep: ';') do |csv|
        csv << ['Balancete de verificação', "#{l(period_from)} a #{l(period_to)}"]
        csv << ['Código', 'Conta', 'Tipo', 'Saldo anterior', 'Débitos', 'Créditos', 'Saldo atual']
        @rows.each do |r|
          csv << [r.account.code, r.account.name, r.account.analytic? ? 'A' : 'S', money(r.opening), money(r.debit),
                  money(r.credit), money(r.closing)]
        end
      end
    end
  end
end
