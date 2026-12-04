# frozen_string_literal: true

module Finance
  # Calendario contabil: fechar e reabrir meses.
  class AccountingPeriodsController < BaseController
    def index
      year = (params[:year].presence || Date.current.year).to_i
      @year = year
      existing = AccountingPeriod.where(year: year).index_by(&:month)
      @periods = (1..12).map { |m| existing[m] || AccountingPeriod.new(year: year, month: m) }
      @counts = JournalEntry.where(date: Date.new(year, 1, 1)..Date.new(year, 12, 31))
                            .group(Arel.sql('EXTRACT(MONTH FROM date)::int')).count
    end

    def close
      period = AccountingPeriod.for_date(Date.new(params[:year].to_i, params[:month].to_i, 1))
      period.close!(current_user)
      redirect_to finance_accounting_periods_path(year: period.year), notice: "#{period.label} fechado."
    end

    def reopen
      period = AccountingPeriod.find_by!(year: params[:year], month: params[:month])
      period.reopen!
      redirect_to finance_accounting_periods_path(year: period.year), notice: "#{period.label} reaberto."
    end
  end
end
