# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Relatórios contábeis' do
  around { |example| with_finance_tenant { example.run } }

  let(:dec) { Date.new(2026, 12, 1) }

  before do
    bank = Finance::BankAccount.create!(name: 'Cora PJ', opening_balance: 10_000, opening_date: Date.new(2026, 11, 30))
    @bank_code = bank.chart_account.code
    post_entry(date: dec + 4, debit: @bank_code, credit: '4.1.01', amount: 2500, description: 'Consultas')
    post_entry(date: dec + 9, debit: '5.4.01', credit: @bank_code, amount: 3000, description: 'Aluguel')
  end

  it 'conta bancária cria conta analítica em 1.1.02 e lança o saldo inicial' do
    expect(@bank_code).to eq('1.1.02.01')
    expect(Finance::BankAccount.first.balance(dec + 30)).to eq(9500)
  end

  it 'razão traz saldo anterior, movimentos e saldo final' do
    ledger = Finance::Ledger.new(chart(@bank_code), from: dec, to: dec.end_of_month)
    expect(ledger.opening_balance).to eq(10_000)
    expect(ledger.rows.map(&:balance)).to eq([12_500, 9_500])
    expect(ledger.closing_balance).to eq(9_500)
  end

  it 'razão de conta sintética soma as analíticas abaixo' do
    ledger = Finance::Ledger.new(chart('1'), from: dec, to: dec.end_of_month)
    expect(ledger.closing_balance).to eq(9_500)
  end

  it 'balancete fecha (débitos = créditos) e consolida sintéticas' do
    tb = Finance::TrialBalance.new(from: dec, to: dec.end_of_month)
    expect(tb).to be_balanced
    rows = tb.rows.index_by { |r| r.account.code }
    expect(rows['4'].closing).to eq(2500)
    expect(rows['5'].closing).to eq(3000)
    expect(rows['1.1.02'].opening).to eq(10_000)
    expect(rows['3.2'].closing).to eq(10_000)
  end
end
