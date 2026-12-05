# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Caixa e baixas do Snap ERP', type: :request do
  let(:operator) { create(:user) }
  let(:account) { operator.account }
  let(:customer) do
    Customer.create!(account: account, name: 'Cliente fictício', email: 'caixa@example.test',
                     phone: '82911110000', cellphone: '82911110000')
  end
  let(:supplier) { Supplier.create!(account_id: account.id, name: 'Fornecedor fictício') }

  before { sign_in operator }

  it 'registra baixa e estorno sem duplicar lançamentos e permite nova baixa' do
    receivable = Finance::Receivable.create!(account: account, customer: customer, source_key: 'demo/in',
                                             description: 'Recebível fictício', amount_cents: 15_000,
                                             installment_number: 1, due_on: Date.current)
    entries = Finance::CashEntry.where(account: account)
    2.times { patch pay_finance_receivable_path(receivable) }
    expect(response).to have_http_status(:see_other)
    expect(entries.pluck(:amount_cents)).to eq([15_000])
    expect(receivable.reload.paid_by).to eq(operator)

    2.times { patch reverse_finance_receivable_path(receivable) }
    expect(receivable.reload.paid_at).to be_nil
    expect(entries.sum(:amount_cents)).to eq(0)
    expect(entries.where.not(reverses_id: nil).count).to eq(1)
    expect(entries.count).to eq(2)

    patch pay_finance_receivable_path(receivable)
    expect(entries.count).to eq(3)
    expect(entries.sum(:amount_cents)).to eq(15_000)
  end

  it 'apresenta pagamento como saída e seu estorno como entrada compensatória' do
    payable = Finance::Payable.create!(account: account, supplier: supplier, source_key: 'demo/out',
                                       description: 'Conta fictícia', amount_cents: 4_500, due_on: Date.current)
    entries = Finance::CashEntry.where(account: account)
    patch pay_finance_payable_path(payable)
    expect(response).to have_http_status(:see_other)
    expect(entries.sum(:amount_cents)).to eq(-4_500)
    patch reverse_finance_payable_path(payable)
    expect(response).to have_http_status(:see_other)
    expect(entries.sum(:amount_cents)).to eq(0)
    expect(payable.reload.paid_at).to be_nil
  end
end
