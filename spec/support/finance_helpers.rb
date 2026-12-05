# frozen_string_literal: true

# Ajuda os testes financeiros: cria uma empresa e roda o bloco dentro dela (acts_as_tenant).
module FinanceHelpers
  def with_finance_tenant(&block)
    account = create(:user).account
    ActsAsTenant.with_tenant(account) do
      Finance::ChartTemplate.install!
      block.call(account)
    end
  end

  def chart(code)
    Finance::ChartAccount.find_by!(code: code)
  end

  def post_entry(date:, debit:, credit:, amount:, description: 'Teste')
    Finance::JournalEntry.create!(
      date: date, description: description,
      lines_attributes: [{ chart_account: chart(debit), debit: amount }, { chart_account: chart(credit), credit: amount }]
    )
  end
end

RSpec.configure do |config|
  config.include FinanceHelpers
  config.include ActiveSupport::Testing::TimeHelpers
end
