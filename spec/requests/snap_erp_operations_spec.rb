# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Operações do núcleo Snap ERP', type: :request do
  let(:operator) { create(:user) }
  let(:account) { operator.account }
  let(:supplier) { Supplier.create!(account_id: account.id, name: 'Fornecedor de teste') }
  let(:customer) do
    Customer.create!(account: account, name: 'Cliente de teste', email: 'operacoes@example.test',
                     phone: '82911110000', cellphone: '82911110000')
  end
  let(:product) { Product.create!(account: account, name: 'Produto do piloto', price: 35) }

  before { sign_in operator }

  def create_draft(kind, party, quantity, amount, installments: 1)
    post operations_documents_path(kind: kind), params: { document: {
      party_id: party.id, first_due_on: '2027-01-31', installments: installments,
      rows: [{ product_id: product.id, quantity: quantity, amount: amount }]
    } }
    expect(response).to have_http_status(:see_other)
    Operations::Document.where(account: account, kind: kind).order(:id).last!
  end

  def confirm(document)
    patch confirm_operations_document_path(kind: document.kind, id: document.id)
    expect(response).to have_http_status(:see_other)
  end

  def cancel(document)
    patch cancel_operations_document_path(kind: document.kind, id: document.id)
    expect(response).to have_http_status(:see_other)
  end

  def balance
    Operations::StockMovement.balance_for(account_id: account.id, product_id: product.id)
  end

  it 'integra compra, venda e estoque ao financeiro sem lançar rascunhos ou duplicar confirmações' do
    compra = create_draft('purchase', supplier, 10, '20,00', installments: 2)
    venda = create_draft('sale', customer, 3, '35,00')
    expect(balance).to eq(0)
    expect(Finance::Payable.where(source_key: compra.source_key)).to be_empty
    expect(Finance::Receivable.where(source_key: venda.source_key)).to be_empty

    confirm(venda)
    expect(venda.reload.confirmed_at).to be_nil
    expect(balance).to eq(0)
    expect(Finance::Receivable.where(source_key: venda.source_key)).to be_empty

    2.times { confirm(compra) }
    expect(balance).to eq(10)
    payables = Finance::Payable.where(account: account, source_key: compra.source_key).order(:installment_number)
    expect(payables.pluck(:amount_cents, :due_on)).to eq([[10_000, Date.new(2027, 1, 31)], [10_000, Date.new(2027, 2, 28)]])

    2.times { confirm(venda) }
    expect(balance).to eq(7)
    receivable = Finance::Receivable.find_by!(account: account, source_key: venda.source_key)
    expect(receivable.amount_cents).to eq(10_500)
    expect(Finance::CashEntry.where(account: account)).to be_empty

    cancel(compra)
    expect(compra.reload.cancelled_at).to be_nil
    expect(payables.where.not(voided_at: nil)).to be_empty
    expect(balance).to eq(7)

    patch pay_finance_receivable_path(receivable)
    cancel(venda)
    expect(venda.reload.cancelled_at).to be_nil
    expect(balance).to eq(7)

    patch reverse_finance_receivable_path(receivable)
    2.times { cancel(venda) }
    expect(balance).to eq(10)
    expect(receivable.reload.voided_at).to be_present
    cancel(compra)
    expect(balance).to eq(0)
    expect(payables.where.not(voided_at: nil).count).to eq(2)
    expect(Finance::CashEntry.where(account: account).sum(:amount_cents)).to eq(0)
  end

  it 'importa uma contagem inicial manual sem duplicar o reenvio e sem aceitar saldo negativo' do
    adjustment = { product_id: product.id, quantity: 4, reason: 'Contagem de teste', token: SecureRandom.uuid }
    2.times do
      post operations_adjust_inventory_path, params: { adjustment: adjustment }
      expect(response).to have_http_status(:see_other)
    end
    expect(balance).to eq(4)
    expect(Operations::StockMovement.where(account: account).count).to eq(1)

    post operations_adjust_inventory_path, params: { adjustment: adjustment.merge(quantity: -5, token: SecureRandom.uuid) }
    expect(response).to have_http_status(:see_other)
    expect(balance).to eq(4)
  end

  it 'confirma todos os itens de uma operação com um único título e histórico por produto' do
    another = Product.create!(account: account, name: 'Segundo produto de teste', price: 12)
    rows = [{ product_id: product.id, quantity: 2, amount: '20,00' },
            { product_id: another.id, quantity: 3, amount: '12,00' }]
    post operations_documents_path(kind: 'purchase'), params: { document: {
      party_id: supplier.id, first_due_on: Date.current.to_s, installments: 1, rows: rows
    } }
    expect(response).to have_http_status(:see_other)
    document = Operations::Document.where(account: account).last!
    confirm(document)
    expect(balance).to eq(2)
    expect(Operations::StockMovement.balance_for(account_id: account.id, product_id: another.id)).to eq(3)
    expect(Finance::Payable.find_by!(account: account, source_key: document.source_key).amount_cents).to eq(7_600)
  end
end
