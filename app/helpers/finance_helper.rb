# frozen_string_literal: true

# Formatacao usada nas telas financeiras.
module FinanceHelper
  def brl(value)
    number_to_currency(value || 0, unit: 'R$', separator: ',', delimiter: '.', format: '%u %n', negative_format: '-%u %n')
  end

  # Valor sem simbolo, para colunas de debito/credito ("—" quando zero).
  def amount_cell(value)
    value.to_d.zero? ? tag.span('—', class: 'text-muted') : number_with_precision(value, precision: 2, separator: ',', delimiter: '.')
  end

  def balance_cell(value)
    css = value.to_d.negative? ? 'text-danger' : nil
    tag.span(number_with_precision(value, precision: 2, separator: ',', delimiter: '.'), class: css)
  end

  def chart_account_options(scope = Finance::ChartAccount.analytic.active.ordered)
    scope.map { |a| [a.label, a.id] }
  end

  def period_filter(path, extra = {})
    render 'finance/shared/period_filter', path: path, extra: extra
  end
end
