# frozen_string_literal: true

# Modulo financeiro e contabil do Snap.Erp.
# As tabelas usam o prefixo finance_ (ex.: Finance::ChartAccount -> finance_chart_accounts).
module Finance
  def self.table_name_prefix
    'finance_'
  end
end
