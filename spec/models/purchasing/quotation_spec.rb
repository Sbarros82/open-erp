# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Purchasing::Quotation do
  let(:user) { create(:user) }
  let(:account) { user.account }
  let(:luva) { Product.create!(account: account, name: 'Luva', price: 30, min_stock: 10) }
  let(:acido) { Product.create!(account: account, name: 'Ácido', price: 400, min_stock: 2, reorder_quantity: 5) }
  let(:a) { Supplier.create!(account_id: account.id, name: 'Fornecedor A', email: 'a@example.test') }
  let(:b) { Supplier.create!(account_id: account.id, name: 'Fornecedor B') }

  around { |ex| ActsAsTenant.with_tenant(account) { ex.run } }

  def stock(product, qty)
    Operations::StockMovement.create!(account: account, product: product, recorded_by: user, source_key: "adj/#{product.id}/#{qty}",
                                      description: 'Ajuste', quantity_delta: qty, occurred_at: Time.current)
  end

  it 'sugere o que está abaixo do mínimo e a rotina diária cria uma cotação só uma vez' do
    stock(luva, 3)
    stock(acido, 5)
    suggestions = Purchasing::ReorderSuggestion.for(account.id)
    expect(suggestions.map { |s| [s.product.name, s.quantity] }).to eq([['Luva', 17]])

    Purchasing::ReorderCheckJob.perform_now
    Purchasing::ReorderCheckJob.perform_now
    quotation = described_class.sole
    expect([quotation.origin, quotation.status, quotation.items.map(&:quantity)]).to eq(['auto', 'draft', [17]])
  end

  it 'envia, recebe respostas pelo link, compara e aprova gerando a compra em rascunho' do
    q = described_class.new(respond_by: Date.current + 2, created_by: user)
    item_luva = q.items.build(product: luva, quantity: 100)
    item_acido = q.items.build(product: acido, quantity: 4)
    q.save!
    inv_a = q.invites.create!(supplier: a)
    inv_b = q.invites.create!(supplier: b)

    allow(Purchasing::QuotationMailer).to receive(:invite).and_call_original
    q.send_invites!(url_for: ->(i) { "http://test/cotacao/#{i.token}" })
    expect(Purchasing::QuotationMailer).to have_received(:invite).with(inv_a, anything).at_least(:once)
    expect(Purchasing::QuotationMailer).not_to have_received(:invite).with(inv_b, anything) # B não tem e-mail
    expect(Purchasing::QuotationInvite.find_by_token(inv_a.reload.token)).to eq(inv_a)
    expect(Purchasing::QuotationInvite.find_by_token('falso')).to be_nil

    inv_a.answer!(price_params: { item_luva.id.to_s => '0,90', item_acido.id.to_s => '410,00' }, delivery_days: '3', payment_terms: '28 dias', notes: '')
    inv_b.answer!(price_params: { item_luva.id.to_s => '0,85', item_acido.id.to_s => '' }, delivery_days: '7', payment_terms: '', notes: '')
    q.reload
    expect(q.best_prices).to eq(item_luva.id => 85, item_acido.id => 41_000)
    expect(inv_a.reload.total_cents).to eq((100 * 90) + (4 * 41_000))

    doc = q.award!(inv_a, user: user)
    expect(doc.supplier).to eq(a)
    expect(doc.items.map { |i| [i.product, i.quantity, i.unit_price_cents] }).to contain_exactly([luva, 100, 90], [acido, 4, 41_000])
    expect(doc.confirmed_at).to be_nil
    expect(q.reload.status).to eq('closed')
    expect { inv_b.reload.answer!(price_params: {}, delivery_days: nil, payment_terms: nil, notes: nil) }
      .to raise_error(Purchasing::Quotation::InvalidTransition)
  end

  it 'recusa preço em formato inválido' do
    q = described_class.new(respond_by: Date.current + 1)
    item = q.items.build(product: luva, quantity: 1)
    q.save!
    invite = q.invites.create!(supplier: a)
    q.update!(status: 'sent')
    expect { invite.reload.answer!(price_params: { item.id.to_s => 'abc' }, delivery_days: nil, payment_terms: nil, notes: nil) }
      .to raise_error(ActiveRecord::RecordInvalid)
  end
end
